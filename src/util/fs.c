#if defined(__APPLE__)
#define _DARWIN_C_SOURCE  /* st_mtimespec is hidden under strict POSIX */
#elif !defined(_WIN32)
#define _POSIX_C_SOURCE 200809L
#endif
#include "fs.h"

#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <direct.h>
#endif

PbPathType pb_path_type(const char* path) {
    if (!path || !*path) return PB_PATH_NONE;
#ifdef _WIN32
    DWORD attr = GetFileAttributesA(path);
    if (attr == INVALID_FILE_ATTRIBUTES) return PB_PATH_NONE;
    return (attr & FILE_ATTRIBUTE_DIRECTORY) ? PB_PATH_DIR : PB_PATH_FILE;
#else
    struct stat st;
    if (stat(path, &st) != 0) return PB_PATH_NONE;
    return S_ISDIR(st.st_mode) ? PB_PATH_DIR : PB_PATH_FILE;
#endif
}

int pb_file_signature(const char* path, long long* mtime, long long* size) {
#ifdef _WIN32
    WIN32_FILE_ATTRIBUTE_DATA data;
    if (!GetFileAttributesExA(path, GetFileExInfoStandard, &data)) return 0;
    if (mtime) *mtime = ((long long)data.ftLastWriteTime.dwHighDateTime << 32) | data.ftLastWriteTime.dwLowDateTime;
    if (size) *size = ((long long)data.nFileSizeHigh << 32) | data.nFileSizeLow;
    return 1;
#else
    struct stat st;
    if (stat(path, &st) != 0) return 0;
#if defined(__APPLE__)
    long long ns = (long long)st.st_mtimespec.tv_sec * 1000000000LL + st.st_mtimespec.tv_nsec;
#else
    long long ns = (long long)st.st_mtim.tv_sec * 1000000000LL + st.st_mtim.tv_nsec;
#endif
    if (mtime) *mtime = ns;
    if (size) *size = (long long)st.st_size;
    return 1;
#endif
}

static int make_one(const char* path) {
#ifdef _WIN32
    return _mkdir(path) == 0 || errno == EEXIST;
#else
    return mkdir(path, 0755) == 0 || errno == EEXIST;
#endif
}

int pb_make_dir(const char* path, char* err, size_t err_len) {
    if (err && err_len) err[0] = '\0';
    char buf[4096];
    size_t len = path ? strlen(path) : 0;
    if (len == 0 || len >= sizeof(buf)) {
        if (err && err_len) snprintf(err, err_len, "invalid path");
        return 0;
    }
    memcpy(buf, path, len + 1);

    // Create every parent: stop at each separator (skipping a leading one and
    // a Windows drive such as "C:\")
    for (size_t i = 1; i < len; i++) {
        if (buf[i] != '/' && buf[i] != '\\') continue;
        if (i == 2 && buf[1] == ':') continue;
        char saved = buf[i];
        buf[i] = '\0';
        if (pb_path_type(buf) == PB_PATH_NONE && !make_one(buf)) {
            if (err && err_len) snprintf(err, err_len, "could not create %s: %s", buf, strerror(errno));
            return 0;
        }
        buf[i] = saved;
    }
    PbPathType t = pb_path_type(buf);
    if (t == PB_PATH_DIR) return 1;
    if (t == PB_PATH_FILE) {
        if (err && err_len) snprintf(err, err_len, "%s exists and is a file", path);
        return 0;
    }
    if (!make_one(buf)) {
        if (err && err_len) snprintf(err, err_len, "could not create %s: %s", path, strerror(errno));
        return 0;
    }
    return 1;
}
