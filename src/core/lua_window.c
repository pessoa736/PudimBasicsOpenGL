#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <stdlib.h>
#include "../platform/window.h"
#include "../render/renderer.h"

#define WINDOW_METATABLE "PudimBasicsGl.Window"

// Helper to get Window* from userdata
static Window* check_window(lua_State* L, int idx) {
    Window** wp = (Window**)luaL_checkudata(L, idx, WINDOW_METATABLE);
    if (*wp == NULL) {
        luaL_error(L, "Window has been destroyed");
    }
    return *wp;
}

static void clear_callbacks(lua_State* L, Window* window);

// The window that input/UI queries and drawing target (the current context)
Window* pudim_get_active_window(void) {
    return window_get_current();
}

// pudim.window.create(width, height, title) -> window userdata
static int l_window_create(lua_State* L) {
    int width = (int)luaL_checkinteger(L, 1);
    int height = (int)luaL_checkinteger(L, 2);
    const char* title = luaL_checkstring(L, 3);
    
    Window* window = window_create(width, height, title);
    if (!window) {
        lua_pushnil(L);
        lua_pushstring(L, "Failed to create window");
        return 2;
    }
    
    // Create userdata to hold the window pointer
    Window** wp = (Window**)lua_newuserdata(L, sizeof(Window*));
    *wp = window;
    
    // Set metatable
    luaL_getmetatable(L, WINDOW_METATABLE);
    lua_setmetatable(L, -2);
    
    return 1;
}

// pudim.window.destroy(window)
static int l_window_destroy(lua_State* L) {
    Window** wp = (Window**)luaL_checkudata(L, 1, WINDOW_METATABLE);
    if (*wp) {
        clear_callbacks(L, *wp);
        window_destroy(*wp);
        *wp = NULL;
    }
    return 0;
}

// __gc metamethod
static int l_window_gc(lua_State* L) {
    return l_window_destroy(L);
}

// pudim.window.should_close(window) -> boolean
static int l_window_should_close(lua_State* L) {
    Window* window = check_window(L, 1);
    lua_pushboolean(L, window_should_close(window));
    return 1;
}

// ── Lua event callbacks ─────────────────────────────────────────────────
// registry[CALLBACKS_KEY][lightuserdata Window*] = { resize = fn, focus = fn }

#define CALLBACKS_KEY "PudimBasicsGl.window_callbacks"

static void push_callbacks_table(lua_State* L) {
    if (lua_getfield(L, LUA_REGISTRYINDEX, CALLBACKS_KEY) != LUA_TTABLE) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_pushvalue(L, -1);
        lua_setfield(L, LUA_REGISTRYINDEX, CALLBACKS_KEY);
    }
}

// Pushes registry[...][window][name] (a function) or returns 0 and pushes nothing
static int push_callback(lua_State* L, Window* window, const char* name) {
    push_callbacks_table(L);
    if (lua_rawgetp(L, -1, window) != LUA_TTABLE) {
        lua_pop(L, 2);
        return 0;
    }
    if (lua_getfield(L, -1, name) != LUA_TFUNCTION) {
        lua_pop(L, 3);
        return 0;
    }
    lua_remove(L, -2);
    lua_remove(L, -2);
    return 1;
}

static void set_callback(lua_State* L, Window* window, const char* name, int fn_idx) {
    push_callbacks_table(L);
    if (lua_rawgetp(L, -1, window) != LUA_TTABLE) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_pushvalue(L, -1);
        lua_rawsetp(L, -3, window);
    }
    lua_pushvalue(L, fn_idx);
    lua_setfield(L, -2, name);
    lua_pop(L, 2);
}

static void clear_callbacks(lua_State* L, Window* window) {
    push_callbacks_table(L);
    lua_pushnil(L);
    lua_rawsetp(L, -2, window);
    lua_pop(L, 1);
}

// Calls the Lua callbacks for events delivered by the last poll. Callbacks
// may create or destroy windows, so the list is rescanned after each call.
static void dispatch_window_events(lua_State* L) {
    int again = 1;
    while (again) {
        again = 0;
        for (Window* w = window_list(); w; w = w->next) {
            if (w->pending_resize) {
                w->pending_resize = 0;
                if (push_callback(L, w, "resize")) {
                    lua_pushinteger(L, w->width);
                    lua_pushinteger(L, w->height);
                    lua_call(L, 2, 0);
                    again = 1;
                    break;
                }
            }
            if (w->pending_focus) {
                w->pending_focus = 0;
                if (push_callback(L, w, "focus")) {
                    lua_pushboolean(L, w->focused);
                    lua_call(L, 1, 0);
                    again = 1;
                    break;
                }
            }
        }
    }
}

// pudim.window.poll_events()
// Starts a new input frame, processes OS events and then calls the
// on_resize / on_focus callbacks of the windows that got those events.
static int l_window_poll_events(lua_State* L) {
    if (window_count() > 0) {
        window_poll_events(window_get_current());
        dispatch_window_events(L);
    }
    return 0;
}

static void opt_function(lua_State* L, int idx) {
    if (!lua_isnoneornil(L, idx)) luaL_checktype(L, idx, LUA_TFUNCTION);
}

// pudim.window.on_resize(window, fn(width, height) | nil)
// fn gets the new framebuffer size in pixels, from window.poll_events().
static int l_window_on_resize(lua_State* L) {
    Window* window = check_window(L, 1);
    opt_function(L, 2);
    lua_settop(L, 2);
    set_callback(L, window, "resize", 2);
    return 0;
}

// pudim.window.on_focus(window, fn(focused) | nil)
static int l_window_on_focus(lua_State* L) {
    Window* window = check_window(L, 1);
    opt_function(L, 2);
    lua_settop(L, 2);
    set_callback(L, window, "focus", 2);
    return 0;
}

// pudim.window.make_current(window)
// Makes the window's OpenGL context current: subsequent drawing, input and UI
// calls target this window.
static int l_window_make_current(lua_State* L) {
    Window* window = check_window(L, 1);
    window_make_current(window);
    return 0;
}

// pudim.window.is_current(window) -> boolean
static int l_window_is_current(lua_State* L) {
    Window* window = check_window(L, 1);
    lua_pushboolean(L, window == window_get_current());
    return 1;
}

// pudim.window.swap_buffers(window)
static int l_window_swap_buffers(lua_State* L) {
    Window* window = check_window(L, 1);
    window_swap_buffers(window);
    return 0;
}

// pudim.window.get_size(window) -> width, height
static int l_window_get_size(lua_State* L) {
    Window* window = check_window(L, 1);
    int w, h;
    window_get_size(window, &w, &h);
    lua_pushinteger(L, w);
    lua_pushinteger(L, h);
    return 2;
}

// pudim.window.get_framebuffer_size(window) -> width, height
// Size in pixels of the drawable area. Differs from get_size on HiDPI screens;
// use it for renderer.begin / read_pixel when exact pixels matter.
static int l_window_get_framebuffer_size(lua_State* L) {
    Window* window = check_window(L, 1);
    int w = 0, h = 0;
    glfwGetFramebufferSize(window->handle, &w, &h);
    lua_pushinteger(L, w);
    lua_pushinteger(L, h);
    return 2;
}

// pudim.window.set_title(window, title)
static int l_window_set_title(lua_State* L) {
    Window* window = check_window(L, 1);
    const char* title = luaL_checkstring(L, 2);
    window_set_title(window, title);
    return 0;
}

// PudimBasicsGl.window.close(window)
static int l_window_close(lua_State* L) {
    Window* window = check_window(L, 1);
    if (window->handle) {
        glfwSetWindowShouldClose(window->handle, GLFW_TRUE);
    }
    return 0;
}

// PudimBasicsGl.window.get_handle(window) -> lightuserdata (GLFWwindow*)
static int l_window_get_handle(lua_State* L) {
    Window* window = check_window(L, 1);
    lua_pushlightuserdata(L, window->handle);
    return 1;
}

// __pairs metamethod for Window userdata - iterate method table
static int l_window_pairs(lua_State* L) {
    // Push methods table (metatable.__index) and return next, methods, nil
    luaL_getmetatable(L, WINDOW_METATABLE);   // +1: metatable
    lua_getfield(L, -1, "__index");         // +1: methods
    lua_remove(L, -2);                        // remove metatable, stack: methods

    // Push next function first
    lua_getglobal(L, "next");               // stack: methods, next

    // Duplicate methods table and push nil for initial key
    lua_pushvalue(L, -2);                     // stack: methods, next, methods
    lua_pushnil(L);                           // stack: methods, next, methods, nil

    // Remove the original methods at bottom so the stack is: next, methods, nil
    lua_remove(L, 1);

    // Return iterator, state, initial
    return 3;
}

// PudimBasicsGl.window.set_vsync(window, enabled)
static int l_window_set_vsync(lua_State* L) {
    Window* window = check_window(L, 1);
    int enabled = lua_toboolean(L, 2);
    window_set_vsync(window, enabled);
    return 0;
}

// PudimBasicsGl.window.get_vsync(window) -> boolean
static int l_window_get_vsync(lua_State* L) {
    Window* window = check_window(L, 1);
    lua_pushboolean(L, window_get_vsync(window));
    return 1;
}

// PudimBasicsGl.window.set_fullscreen(window, fullscreen)
static int l_window_set_fullscreen(lua_State* L) {
    Window* window = check_window(L, 1);
    int fullscreen = lua_toboolean(L, 2);
    window_set_fullscreen(window, fullscreen);
    return 0;
}

// PudimBasicsGl.window.is_fullscreen(window) -> boolean
static int l_window_is_fullscreen(lua_State* L) {
    Window* window = check_window(L, 1);
    lua_pushboolean(L, window_is_fullscreen(window));
    return 1;
}

// PudimBasicsGl.window.toggle_fullscreen(window)
static int l_window_toggle_fullscreen(lua_State* L) {
    Window* window = check_window(L, 1);
    window_toggle_fullscreen(window);
    return 0;
}

// PudimBasicsGl.window.set_size(window, width, height)
static int l_window_set_size(lua_State* L) {
    Window* window = check_window(L, 1);
    int width = (int)luaL_checkinteger(L, 2);
    int height = (int)luaL_checkinteger(L, 3);
    window_set_size(window, width, height);
    return 0;
}

// PudimBasicsGl.window.get_position(window) -> x, y
static int l_window_get_position(lua_State* L) {
    Window* window = check_window(L, 1);
    int x, y;
    window_get_position(window, &x, &y);
    lua_pushinteger(L, x);
    lua_pushinteger(L, y);
    return 2;
}

// PudimBasicsGl.window.set_position(window, x, y)
static int l_window_set_position(lua_State* L) {
    Window* window = check_window(L, 1);
    int x = (int)luaL_checkinteger(L, 2);
    int y = (int)luaL_checkinteger(L, 3);
    window_set_position(window, x, y);
    return 0;
}

// PudimBasicsGl.window.focus(window)
static int l_window_focus(lua_State* L) {
    Window* window = check_window(L, 1);
    window_focus(window);
    return 0;
}

// PudimBasicsGl.window.is_focused(window) -> boolean
static int l_window_is_focused(lua_State* L) {
    Window* window = check_window(L, 1);
    lua_pushboolean(L, window_is_focused(window));
    return 1;
}

// PudimBasicsGl.window.set_resizable(window, resizable)
static int l_window_set_resizable(lua_State* L) {
    Window* window = check_window(L, 1);
    int resizable = lua_toboolean(L, 2);
    window_set_resizable(window, resizable);
    return 0;
}

static const luaL_Reg window_funcs[] = {
    {"create", l_window_create},
    {"destroy", l_window_destroy},
    {"should_close", l_window_should_close},
    {"poll_events", l_window_poll_events},
    {"on_resize", l_window_on_resize},
    {"on_focus", l_window_on_focus},
    {"swap_buffers", l_window_swap_buffers},
    {"make_current", l_window_make_current},
    {"is_current", l_window_is_current},
    {"get_size", l_window_get_size},
    {"get_framebuffer_size", l_window_get_framebuffer_size},
    {"set_size", l_window_set_size},
    {"set_title", l_window_set_title},
    {"close", l_window_close},
    {"get_handle", l_window_get_handle},
    {"set_vsync", l_window_set_vsync},
    {"get_vsync", l_window_get_vsync},
    {"set_fullscreen", l_window_set_fullscreen},
    {"is_fullscreen", l_window_is_fullscreen},
    {"toggle_fullscreen", l_window_toggle_fullscreen},
    {"get_position", l_window_get_position},
    {"set_position", l_window_set_position},
    {"focus", l_window_focus},
    {"is_focused", l_window_is_focused},
    {"set_resizable", l_window_set_resizable},
    {NULL, NULL}
};

// tostring(window) -> "Window(800x600 \"title\")"
static int l_window_tostring(lua_State* L) {
    Window** wp = (Window**)luaL_checkudata(L, 1, WINDOW_METATABLE);
    if (!*wp) {
        lua_pushliteral(L, "Window(destroyed)");
        return 1;
    }
    int w, h;
    window_get_size(*wp, &w, &h);
    lua_pushfstring(L, "Window(%dx%d \"%s\"%s)", w, h, (*wp)->title ? (*wp)->title : "",
                    window_get_current() == *wp ? ", current" : "");
    return 1;
}

static const luaL_Reg window_meta[] = {
    {"__gc", l_window_gc},
    {"__tostring", l_window_tostring},
    {NULL, NULL}
};

void lua_register_window_api(lua_State* L) {
    // Create metatable for Window userdata
    luaL_newmetatable(L, WINDOW_METATABLE);
    // Set basic metamethods (__gc)
    luaL_setfuncs(L, window_meta, 0);

    // Create methods table and set it as __index for object:method() calls
    lua_newtable(L);
    luaL_setfuncs(L, window_funcs, 0);         // push methods table
    lua_setfield(L, -2, "__index");           // metatable.__index = methods (pops methods)

    // Set __pairs metamethod so `pairs(window)` iterates method names
    lua_pushstring(L, "__pairs");
    lua_pushcfunction(L, l_window_pairs);
    lua_settable(L, -3);

    lua_pop(L, 1); // pop metatable

    // Get or create PudimBasicsGl table
    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }

    // Create window subtable (module-level functions)
    lua_newtable(L);
    luaL_setfuncs(L, window_funcs, 0);
    lua_setfield(L, -2, "window");

    lua_pop(L, 1);
}
