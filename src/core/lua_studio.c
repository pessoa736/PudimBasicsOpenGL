#include <lua.h>
#include <lauxlib.h>
#include <sys/stat.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include "../util/fs.h"

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#else
#include <dirent.h>
#endif

// Portable directory listing: pushes a table with the entry names (without
// "." and ".."), or nil + message. Uses the Win32 API on Windows (works with
// MSVC, which has no dirent.h) and POSIX dirent elsewhere.
static int push_dir_entries(lua_State* L, const char* path) {
#ifdef _WIN32
    char pattern[MAX_PATH];
    size_t len = strlen(path);
    if (len + 3 > sizeof(pattern)) {
        lua_pushnil(L);
        lua_pushstring(L, "Path too long");
        return 2;
    }
    const char* sep = (len > 0 && (path[len - 1] == '/' || path[len - 1] == '\\')) ? "" : "\\";
    snprintf(pattern, sizeof(pattern), "%s%s*", path, sep);

    WIN32_FIND_DATAA data;
    HANDLE h = FindFirstFileA(pattern, &data);
    if (h == INVALID_HANDLE_VALUE) {
        lua_pushnil(L);
        lua_pushstring(L, "Could not open directory");
        return 2;
    }

    lua_newtable(L);
    int i = 1;
    do {
        if (strcmp(data.cFileName, ".") != 0 && strcmp(data.cFileName, "..") != 0) {
            lua_pushstring(L, data.cFileName);
            lua_rawseti(L, -2, i++);
        }
    } while (FindNextFileA(h, &data));
    FindClose(h);
    return 1;
#else
    DIR* dir = opendir(path);
    if (!dir) {
        lua_pushnil(L);
        lua_pushstring(L, "Could not open directory");
        return 2;
    }

    lua_newtable(L);
    int i = 1;
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") != 0 && strcmp(entry->d_name, "..") != 0) {
            lua_pushstring(L, entry->d_name);
            lua_rawseti(L, -2, i++);
        }
    }
    closedir(dir);
    return 1;
#endif
}

// pb.studio.list_dir(path)
// Returns a table of filenames inside a directory
static int l_studio_list_dir(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2; // tolerate method calls
    const char* path = luaL_checkstring(L, arg);
    return push_dir_entries(L, path);
}

// pb.studio.get_file_modified_time(path)
// Returns an integer representing the last modified timestamp. Ideal for hot-reloading shaders!
static int l_studio_get_file_modified_time(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2;
    const char* path = luaL_checkstring(L, arg);
    
#if defined(_MSC_VER)
    struct _stat64 attr;
    if (_stat64(path, &attr) == 0) {
#else
    struct stat attr;
    if (stat(path, &attr) == 0) {
#endif
        lua_pushinteger(L, (lua_Integer)attr.st_mtime);
        return 1;
    }
    lua_pushnil(L);
    return 1;
}

// pb.studio.copy_file(src, dest)
// Copies a file. Essential for exporting bundled studio projects.
static int l_studio_copy_file(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2;
    const char* src = luaL_checkstring(L, arg);
    const char* dest = luaL_checkstring(L, arg + 1);

    FILE* fsrc = fopen(src, "rb");
    if (!fsrc) {
        lua_pushboolean(L, 0);
        lua_pushstring(L, "Failed to open source file");
        return 2;
    }

    FILE* fdest = fopen(dest, "wb");
    if (!fdest) {
        fclose(fsrc);
        lua_pushboolean(L, 0);
        lua_pushstring(L, "Failed to open destination file");
        return 2;
    }

    char buffer[8192];
    size_t bytes;
    while ((bytes = fread(buffer, 1, sizeof(buffer), fsrc)) > 0) {
        fwrite(buffer, 1, bytes, fdest);
    }

    fclose(fsrc);
    fclose(fdest);

    lua_pushboolean(L, 1);
    return 1;
}

// pb.studio.make_dir(path) -> true | nil, err   (creates missing parents)
static int l_studio_make_dir(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2;
    const char* path = luaL_checkstring(L, arg);
    char err[512];
    if (!pb_make_dir(path, err, sizeof(err))) {
        lua_pushnil(L);
        lua_pushstring(L, err);
        return 2;
    }
    lua_pushboolean(L, 1);
    return 1;
}

// pb.studio.exists(path) -> boolean, "file" | "directory" | nil
static int l_studio_exists(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2;
    PbPathType t = pb_path_type(luaL_checkstring(L, arg));
    lua_pushboolean(L, t != PB_PATH_NONE);
    if (t == PB_PATH_FILE) lua_pushliteral(L, "file");
    else if (t == PB_PATH_DIR) lua_pushliteral(L, "directory");
    else lua_pushnil(L);
    return 2;
}

// ── File watcher (hot reload) ────────────────────────────────────────────
// A watcher remembers the signature (mtime + size) of the watched files.
// Directories are watched one level deep: files added, changed or removed
// directly inside them are reported.

#define WATCHER_METATABLE "PudimBasicsGl.Watcher"

typedef struct {
    char* path;
    long long mtime, size;
    int exists;
} WatchEntry;

typedef struct {
    char** roots;
    int root_count;
    WatchEntry* files;
    int file_count;
} Watcher;

static Watcher* check_watcher(lua_State* L, int idx) {
    return (Watcher*)luaL_checkudata(L, idx, WATCHER_METATABLE);
}

static char* dup_string(const char* s) {
    size_t n = strlen(s) + 1;
    char* d = (char*)malloc(n);
    if (d) memcpy(d, s, n);
    return d;
}

static void free_entries(WatchEntry* e, int n) {
    for (int i = 0; i < n; i++) free(e[i].path);
    free(e);
}

// Pushes the paths currently covered by the roots into a Lua table (stack top)
static void collect_paths(lua_State* L, Watcher* w) {
    lua_newtable(L);
    int n = 0;
    for (int r = 0; r < w->root_count; r++) {
        const char* root = w->roots[r];
        if (pb_path_type(root) == PB_PATH_DIR) {
            if (push_dir_entries(L, root) != 1) {  // unreadable: nil + msg
                lua_pop(L, 2);
                continue;
            }
            size_t rl = strlen(root);
            int sep = rl > 0 && (root[rl - 1] == '/' || root[rl - 1] == '\\');
            lua_Integer cnt = luaL_len(L, -1);
            for (lua_Integer i = 1; i <= cnt; i++) {
                lua_rawgeti(L, -1, i);
                lua_pushfstring(L, "%s%s%s", root, sep ? "" : "/", lua_tostring(L, -1));
                lua_remove(L, -2);
                if (pb_path_type(lua_tostring(L, -1)) == PB_PATH_FILE) {
                    lua_rawseti(L, -3, ++n);
                } else {
                    lua_pop(L, 1);
                }
            }
            lua_pop(L, 1);
        } else {
            lua_pushstring(L, root);  // a file (reported even if it vanishes)
            lua_rawseti(L, -2, ++n);
        }
    }
}

static int find_entry(const WatchEntry* e, int n, const char* path) {
    for (int i = 0; i < n; i++) if (strcmp(e[i].path, path) == 0) return i;
    return -1;
}

// Takes a new snapshot; if `report`, pushes the list of changed paths
static void snapshot(lua_State* L, Watcher* w, int report) {
    collect_paths(L, w);
    int paths_idx = lua_gettop(L);
    int n = (int)luaL_len(L, paths_idx);
    WatchEntry* next = (WatchEntry*)calloc((size_t)(n > 0 ? n : 1), sizeof(WatchEntry));
    if (!next) luaL_error(L, "out of memory");

    if (report) lua_newtable(L);
    int changed = 0;
    for (int i = 0; i < n; i++) {
        lua_rawgeti(L, paths_idx, i + 1);
        const char* path = lua_tostring(L, -1);
        next[i].path = dup_string(path);
        next[i].exists = pb_file_signature(path, &next[i].mtime, &next[i].size);
        if (report) {
            int k = find_entry(w->files, w->file_count, path);
            int differs = k < 0 ? next[i].exists
                : (w->files[k].exists != next[i].exists || w->files[k].mtime != next[i].mtime ||
                   w->files[k].size != next[i].size);
            if (differs) {
                lua_pushvalue(L, -1);
                lua_rawseti(L, -3, ++changed);
            }
        }
        lua_pop(L, 1);
    }
    if (report) {
        // Files that disappeared from a watched directory
        for (int k = 0; k < w->file_count; k++) {
            if (w->files[k].exists && find_entry(next, n, w->files[k].path) < 0) {
                lua_pushstring(L, w->files[k].path);
                lua_rawseti(L, -2, ++changed);
            }
        }
    }
    free_entries(w->files, w->file_count);
    w->files = next;
    w->file_count = n;
    lua_remove(L, paths_idx);
}

static void watcher_add_root(lua_State* L, Watcher* w, const char* path) {
    char** roots = (char**)realloc(w->roots, sizeof(char*) * (size_t)(w->root_count + 1));
    if (!roots) luaL_error(L, "out of memory");
    w->roots = roots;
    w->roots[w->root_count] = dup_string(path);
    if (!w->roots[w->root_count]) luaL_error(L, "out of memory");
    w->root_count++;
}

// pb.studio.watch(path | {paths...}) -> Watcher
// watcher:poll() returns the files changed since the last poll (or since
// watch()), as a list: empty when nothing changed.
static int l_studio_watch(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1) && lua_type(L, 2) != LUA_TNONE) arg = 2;  // pb.studio:watch(x)
    Watcher* w = (Watcher*)lua_newuserdatauv(L, sizeof(Watcher), 0);
    memset(w, 0, sizeof(*w));
    luaL_setmetatable(L, WATCHER_METATABLE);
    if (lua_istable(L, arg)) {
        lua_Integer n = luaL_len(L, arg);
        for (lua_Integer i = 1; i <= n; i++) {
            lua_rawgeti(L, arg, i);
            if (!lua_isstring(L, -1)) return luaL_error(L, "watch: paths must be strings");
            watcher_add_root(L, w, lua_tostring(L, -1));
            lua_pop(L, 1);
        }
    } else {
        watcher_add_root(L, w, luaL_checkstring(L, arg));
    }
    snapshot(L, w, 0);
    return 1;
}

// watcher:add(path)
static int l_watcher_add(lua_State* L) {
    Watcher* w = check_watcher(L, 1);
    const char* path = luaL_checkstring(L, 2);
    watcher_add_root(L, w, path);
    // Start tracking the new path without reporting it as changed
    WatchEntry* saved = w->files;
    int saved_n = w->file_count;
    w->files = NULL;
    w->file_count = 0;
    snapshot(L, w, 0);
    // Keep the old signatures for paths already tracked (changes stay pending)
    for (int i = 0; i < w->file_count; i++) {
        int k = find_entry(saved, saved_n, w->files[i].path);
        if (k >= 0) {
            w->files[i].mtime = saved[k].mtime;
            w->files[i].size = saved[k].size;
            w->files[i].exists = saved[k].exists;
        }
    }
    free_entries(saved, saved_n);
    return 0;
}

// watcher:poll() -> { changed paths }
static int l_watcher_poll(lua_State* L) {
    Watcher* w = check_watcher(L, 1);
    snapshot(L, w, 1);
    return 1;
}

static int l_watcher_gc(lua_State* L) {
    Watcher* w = (Watcher*)luaL_checkudata(L, 1, WATCHER_METATABLE);
    for (int i = 0; i < w->root_count; i++) free(w->roots[i]);
    free(w->roots);
    free_entries(w->files, w->file_count);
    w->roots = NULL;
    w->files = NULL;
    w->root_count = 0;
    w->file_count = 0;
    return 0;
}

// tostring(watcher) -> "Watcher(2 paths, 14 files)"
static int l_watcher_tostring(lua_State* L) {
    Watcher* w = check_watcher(L, 1);
    lua_pushfstring(L, "Watcher(%d path%s, %d file%s)", w->root_count, w->root_count == 1 ? "" : "s",
                    w->file_count, w->file_count == 1 ? "" : "s");
    return 1;
}

static const luaL_Reg watcher_methods[] = {
    {"add", l_watcher_add},
    {"poll", l_watcher_poll},
    {NULL, NULL}
};

static const luaL_Reg studio_functions[] = {
    {"make_dir", l_studio_make_dir},
    {"exists", l_studio_exists},
    {"watch", l_studio_watch},
    {"list_dir", l_studio_list_dir},
    {"get_file_modified_time", l_studio_get_file_modified_time},
    {"copy_file", l_studio_copy_file},
    {NULL, NULL}
};

void lua_register_studio_api(lua_State* L) {
    luaL_newmetatable(L, WATCHER_METATABLE);
    lua_pushvalue(L, -1);
    lua_setfield(L, -2, "__index");
    luaL_setfuncs(L, watcher_methods, 0);
    lua_pushcfunction(L, l_watcher_gc);
    lua_setfield(L, -2, "__gc");
    lua_pushcfunction(L, l_watcher_tostring);
    lua_setfield(L, -2, "__tostring");
    lua_pop(L, 1);

    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }
    lua_newtable(L);
    luaL_setfuncs(L, studio_functions, 0);
    lua_setfield(L, -2, "studio");
    lua_pop(L, 1);
}
