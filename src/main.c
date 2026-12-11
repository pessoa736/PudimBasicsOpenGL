/*
 * PudimBasicsGl - Pudim OpenGL Basics
 * A simple 2D graphics library for Lua using OpenGL
 * 
 * Usage in Lua:
 *   local pb = require("PudimBasicsGl")
 *   
 *   local window = pb.window.create(800, 600, "My App")
 *   pb.renderer.init()
 *   
 *   while not pb.window.should_close(window) do
 *       pb.renderer.clear(0.1, 0.1, 0.15, 1.0)
 *       pb.renderer.begin(800, 600)
 *       -- draw stuff
 *       pb.renderer.finish()
 *       pb.window.swap_buffers(window)
 *       pb.window.poll_events()
 *   end
 *   
 *   pb.window.destroy(window)
 */

#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

// Forward declarations for API registration
extern void lua_register_window_api(lua_State* L);
extern void lua_register_renderer_api(lua_State* L);
extern void lua_register_time_api(lua_State* L);
extern void lua_register_texture_api(lua_State* L);
extern void lua_register_input_api(lua_State* L);
extern void lua_register_audio_api(lua_State* L);
extern void lua_register_text_api(lua_State* L);
extern void lua_register_camera_api(lua_State* L);
extern void lua_register_shader_api(lua_State* L);
extern void lua_register_studio_api(lua_State* L);
extern void lua_register_ui_api(lua_State* L);
extern void lua_register_math_api(lua_State* L);

#include "platform/window.h"
#include "audio/audio.h"
#include "util/log.h"
#include "lua/run_lua.h"

// PudimBasicsGl.set_log_level(level)
// level: "none" | "error" | "warn" | "info" | "debug"
static int l_set_log_level(lua_State* L) {
    const char* name = luaL_checkstring(L, lua_istable(L, 1) ? 2 : 1);
    int level = pb_log_level_from_name(name);
    if (level < 0) {
        return luaL_error(L, "invalid log level '%s' (use none, error, warn, info or debug)", name);
    }
    pb_log_set_level((PbLogLevel)level);
    return 0;
}

// PudimBasicsGl.get_log_level() -> string
static int l_get_log_level(lua_State* L) {
    lua_pushstring(L, pb_log_level_name(pb_log_get_level()));
    return 1;
}

// Finalizer of a sentinel kept in the registry: runs when the Lua state is
// closed, after the Window and Sound userdata (created later) have been
// collected, and before Lua unloads this library. The audio engine must stop
// here: its mixing thread runs code of this library and would crash once the
// library is unloaded.
static int l_module_gc(lua_State* L) {
    (void)L;
    audio_shutdown();
    window_shutdown_platform();
    return 0;
}

static void register_shutdown_sentinel(lua_State* L) {
    lua_getfield(L, LUA_REGISTRYINDEX, "PudimBasicsGl.sentinel");
    int exists = !lua_isnil(L, -1);
    lua_pop(L, 1);
    if (exists) return;

    lua_newuserdata(L, 1);
    lua_newtable(L);
    lua_pushcfunction(L, l_module_gc);
    lua_setfield(L, -2, "__gc");
    lua_setmetatable(L, -2);
    lua_setfield(L, LUA_REGISTRYINDEX, "PudimBasicsGl.sentinel");
}

// Module entry point - called when require("PudimBasicsGl") is used
// Library version (MAJOR.MINOR.PATCH). Keep in sync with the rockspec:
// scripts/new_release.lua refuses to release when they differ.
#define PB_VERSION "1.3.0"

int luaopen_PudimBasicsGl(lua_State* L) {
    register_shutdown_sentinel(L);
    pb_log_init_from_env();

    // Create the main 'PudimBasicsGl' table
    lua_newtable(L);
    
    // Store it as a global for the sub-modules to find
    lua_pushvalue(L, -1);
    lua_setglobal(L, "PudimBasicsGl");
    
    // Register API modules
    lua_register_window_api(L);
    lua_register_renderer_api(L);
    lua_register_time_api(L);
    lua_register_texture_api(L);
    lua_register_input_api(L);
    lua_register_audio_api(L);
    lua_register_text_api(L);
    lua_register_camera_api(L);
    lua_register_shader_api(L);
    lua_register_studio_api(L);
    lua_register_ui_api(L);
    lua_register_math_api(L);

    lua_pushliteral(L, PB_VERSION);
    lua_setfield(L, -2, "VERSION");

    lua_pushcfunction(L, l_set_log_level);
    lua_setfield(L, -2, "set_log_level");
    lua_pushcfunction(L, l_get_log_level);
    lua_setfield(L, -2, "get_log_level");

    // pb.run{...}: optional main loop written in Lua (src/lua/run.lua)
    if (luaL_loadbuffer(L, pb_run_lua, sizeof(pb_run_lua) - 1, "=PudimBasicsGl/run.lua") != LUA_OK) {
        return lua_error(L);
    }
    lua_pushvalue(L, -2);
    lua_call(L, 1, 1);
    lua_setfield(L, -2, "run");
    
    // Return the PudimBasicsGl table
    return 1;
}
