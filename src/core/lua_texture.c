#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <stdlib.h>
#include <string.h>
#include "../render/texture.h"

#define TEXTURE_METATABLE "PudimBasicsGl.Texture"

#include "../render/gl_context.h"

// Helper to get texture from userdata
static Texture** check_texture(lua_State* L, int index) {
    return (Texture**)luaL_checkudata(L, index, TEXTURE_METATABLE);
}

// PudimBasicsGl.texture.load(filepath) -> Texture
// Accept optional self when called as module:load(filepath)
static int l_texture_load(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2; // allow pb.texture:load(path)
    const char* filepath = luaL_checkstring(L, arg);
    
    if (gl_ctx_current_context() == 0) {
        lua_pushnil(L);
        lua_pushstring(L, "No OpenGL context: create a window first");
        return 2;
    }
    
    Texture* tex = texture_load(filepath);
    if (!tex) {
        lua_pushnil(L);
        lua_pushfstring(L, "Failed to load texture: %s", filepath);
        return 2;
    }
    
    Texture** udata = (Texture**)lua_newuserdata(L, sizeof(Texture*));
    *udata = tex;
    
    luaL_getmetatable(L, TEXTURE_METATABLE);
    lua_setmetatable(L, -2);
    
    return 1;
}

// PudimBasicsGl.texture.load_with_colorkey(filepath, r, g, b) -> Texture
static int l_texture_load_with_colorkey(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2; // allow pb.texture:load_with_colorkey(path, r, g, b)
    
    const char* filepath = luaL_checkstring(L, arg);
    
    // Accept color key as integers 0-255 or optionally a color table (TODO maybe just integers for simplicity)
    // To match typical Lua 2D frameworks, we expect 0-255 integers for exact chroma key matches.
    int r = (int)luaL_checknumber(L, arg + 1);
    int g = (int)luaL_checknumber(L, arg + 2);
    int b = (int)luaL_checknumber(L, arg + 3);
    
    // Clamp
    if (r < 0) r = 0;
    if (r > 255) r = 255;
    if (g < 0) g = 0;
    if (g > 255) g = 255;
    if (b < 0) b = 0;
    if (b > 255) b = 255;
    
    if (gl_ctx_current_context() == 0) {
        lua_pushnil(L);
        lua_pushstring(L, "No OpenGL context: create a window first");
        return 2;
    }
    
    Texture* tex = texture_load_with_colorkey(filepath, (unsigned char)r, (unsigned char)g, (unsigned char)b);
    if (!tex) {
        lua_pushnil(L);
        lua_pushfstring(L, "Failed to load texture with colorkey: %s", filepath);
        return 2;
    }
    
    Texture** udata = (Texture**)lua_newuserdata(L, sizeof(Texture*));
    *udata = tex;
    
    luaL_getmetatable(L, TEXTURE_METATABLE);
    lua_setmetatable(L, -2);
    
    return 1;
}

// PudimBasicsGl.texture.create(width, height, data?) -> Texture
// Accept optional self when called as module:create(width, height, data?)
static int l_texture_create(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2; // allow pb.texture:create(w,h,...)
    int width = (int)luaL_checkinteger(L, arg);
    int height = (int)luaL_checkinteger(L, arg + 1);
    
    if (gl_ctx_current_context() == 0) {
        lua_pushnil(L);
        lua_pushstring(L, "No OpenGL context: create a window first");
        return 2;
    }
    if (width <= 0 || height <= 0) {
        lua_pushnil(L);
        lua_pushstring(L, "Texture size must be positive");
        return 2;
    }
    
    unsigned char* data = NULL;
    
    // If data table provided, use it
    if (lua_istable(L, arg + 2)) {
        int size = width * height * 4;
        data = (unsigned char*)malloc(size);
        if (!data) {
            lua_pushnil(L);
            lua_pushstring(L, "Failed to allocate texture data");
            return 2;
        }
        for (int i = 0; i < size; i++) {
            lua_rawgeti(L, arg + 2, i + 1);
            data[i] = (unsigned char)lua_tointeger(L, -1);
            lua_pop(L, 1);
        }
    }
    
    Texture* tex = texture_create(width, height, data);
    if (data) free(data);
    
    if (!tex) {
        lua_pushnil(L);
        lua_pushstring(L, "Failed to create texture");
        return 2;
    }
    
    Texture** udata = (Texture**)lua_newuserdata(L, sizeof(Texture*));
    *udata = tex;
    
    luaL_getmetatable(L, TEXTURE_METATABLE);
    lua_setmetatable(L, -2);
    
    return 1;
}

// PudimBasicsGl.texture.create_target(width, height) -> Texture | nil, err
// An empty (transparent) texture you can draw into with renderer.set_target.
static int l_texture_create_target(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2;
    int w = (int)luaL_checkinteger(L, arg);
    int h = (int)luaL_checkinteger(L, arg + 1);
    if (gl_ctx_current_context() == 0) {
        lua_pushnil(L);
        lua_pushstring(L, "No OpenGL context: create a window first");
        return 2;
    }
    if (w <= 0 || h <= 0) {
        lua_pushnil(L);
        lua_pushstring(L, "Render target size must be positive");
        return 2;
    }
    Texture* tex = texture_create_target(w, h);
    if (!tex) {
        lua_pushnil(L);
        lua_pushfstring(L, "Failed to create a %dx%d render target", w, h);
        return 2;
    }
    Texture** udata = (Texture**)lua_newuserdata(L, sizeof(Texture*));
    *udata = tex;
    luaL_getmetatable(L, TEXTURE_METATABLE);
    lua_setmetatable(L, -2);
    return 1;
}

// texture:is_target() -> boolean
static int l_texture_is_target(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    lua_pushboolean(L, *tex && (*tex)->is_target);
    return 1;
}

// texture:set_filter("nearest" | "linear")
static int l_texture_set_filter(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    static const char* const names[] = { "nearest", "linear", NULL };
    int linear = luaL_checkoption(L, 2, NULL, names);
    if (*tex) texture_set_filter(*tex, linear);
    return 0;
}

// texture:set_wrap("clamp" | "repeat" | "mirror")
static int l_texture_set_wrap(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    static const char* const names[] = { "clamp", "repeat", "mirror", NULL };
    static const GLenum modes[] = { GL_CLAMP_TO_EDGE, GL_REPEAT, GL_MIRRORED_REPEAT };
    int opt = luaL_checkoption(L, 2, NULL, names);
    if (*tex) texture_set_wrap(*tex, modes[opt]);
    return 0;
}

static void read_point_list(lua_State* L, int idx, float out[8], const char* what) {
    luaL_checktype(L, idx, LUA_TTABLE);
    if (luaL_len(L, idx) != 8) {
        luaL_error(L, "%s must have 8 numbers {x1,y1, x2,y2, x3,y3, x4,y4}", what);
    }
    for (int i = 0; i < 8; i++) {
        lua_rawgeti(L, idx, i + 1);
        if (!lua_isnumber(L, -1)) luaL_error(L, "%s[%d] is not a number", what, i + 1);
        out[i] = (float)lua_tonumber(L, -1);
        lua_pop(L, 1);
    }
}

// texture:draw_quad(points, uvs?, r?, g?, b?, a?)
// points = {x1,y1, x2,y2, x3,y3, x4,y4} (e.g. top-left, top-right,
// bottom-right, bottom-left); uvs the same order in 0..1 (default: whole texture)
static int l_texture_draw_quad(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    float xy[8];
    float uv[8] = { 0, 0, 1, 0, 1, 1, 0, 1 };
    read_point_list(L, 2, xy, "points");
    if (!lua_isnoneornil(L, 3)) read_point_list(L, 3, uv, "uvs");
    float r = (float)luaL_optnumber(L, 4, 1.0);
    float g = (float)luaL_optnumber(L, 5, 1.0);
    float b = (float)luaL_optnumber(L, 6, 1.0);
    float a = (float)luaL_optnumber(L, 7, 1.0);
    if (*tex) render_texture_quad(*tex, xy, uv, r, g, b, a);
    return 0;
}

// texture:destroy()
static int l_texture_destroy(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (*tex) {
        texture_destroy(*tex);
        *tex = NULL;
    }
    return 0;
}

// texture:is_valid() -> boolean
// False after destroy() or once the window (OpenGL context) it belongs to is gone
static int l_texture_is_valid(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    lua_pushboolean(L, *tex && texture_is_valid(*tex));
    return 1;
}

// texture:get_size() -> width, height
static int l_texture_get_size(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) {
        lua_pushnil(L);
        lua_pushnil(L);
        return 2;
    }
    lua_pushinteger(L, (*tex)->width);
    lua_pushinteger(L, (*tex)->height);
    return 2;
}

// texture:get_width() -> number
static int l_texture_get_width(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    lua_pushinteger(L, *tex ? (*tex)->width : 0);
    return 1;
}

// texture:get_height() -> number
static int l_texture_get_height(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    lua_pushinteger(L, *tex ? (*tex)->height : 0);
    return 1;
}

// texture:draw(x, y, width?, height?)
static int l_texture_draw(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) return 0;
    
    float x = (float)luaL_checknumber(L, 2);
    float y = (float)luaL_checknumber(L, 3);
    float w = (float)luaL_optnumber(L, 4, (*tex)->width);
    float h = (float)luaL_optnumber(L, 5, (*tex)->height);
    
    render_texture(*tex, x, y, w, h);
    return 0;
}

// texture:draw_tinted(x, y, w, h, r, g, b, a?)
static int l_texture_draw_tinted(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) return 0;
    
    float x = (float)luaL_checknumber(L, 2);
    float y = (float)luaL_checknumber(L, 3);
    float w = (float)luaL_checknumber(L, 4);
    float h = (float)luaL_checknumber(L, 5);
    float r = (float)luaL_checknumber(L, 6);
    float g = (float)luaL_checknumber(L, 7);
    float b = (float)luaL_checknumber(L, 8);
    float a = (float)luaL_optnumber(L, 9, 1.0);
    
    render_texture_tinted(*tex, x, y, w, h, r, g, b, a);
    return 0;
}

// texture:draw_rotated(x, y, w, h, angle)
static int l_texture_draw_rotated(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) return 0;
    
    float x = (float)luaL_checknumber(L, 2);
    float y = (float)luaL_checknumber(L, 3);
    float w = (float)luaL_checknumber(L, 4);
    float h = (float)luaL_checknumber(L, 5);
    float angle = (float)luaL_checknumber(L, 6);
    
    render_texture_rotated(*tex, x, y, w, h, angle);
    return 0;
}

// texture:draw_ex(x, y, w, h, angle, origin_x, origin_y, r, g, b, a?)
static int l_texture_draw_ex(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) return 0;
    
    float x = (float)luaL_checknumber(L, 2);
    float y = (float)luaL_checknumber(L, 3);
    float w = (float)luaL_checknumber(L, 4);
    float h = (float)luaL_checknumber(L, 5);
    float angle = (float)luaL_checknumber(L, 6);
    float ox = (float)luaL_optnumber(L, 7, 0.5);
    float oy = (float)luaL_optnumber(L, 8, 0.5);
    float r = (float)luaL_optnumber(L, 9, 1.0);
    float g = (float)luaL_optnumber(L, 10, 1.0);
    float b = (float)luaL_optnumber(L, 11, 1.0);
    float a = (float)luaL_optnumber(L, 12, 1.0);
    
    render_texture_ex(*tex, x, y, w, h, angle, ox, oy, r, g, b, a);
    return 0;
}

// texture:draw_region(x, y, w, h, src_x, src_y, src_w, src_h)
static int l_texture_draw_region(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) return 0;
    
    float x = (float)luaL_checknumber(L, 2);
    float y = (float)luaL_checknumber(L, 3);
    float w = (float)luaL_checknumber(L, 4);
    float h = (float)luaL_checknumber(L, 5);
    float sx = (float)luaL_checknumber(L, 6);
    float sy = (float)luaL_checknumber(L, 7);
    float sw = (float)luaL_checknumber(L, 8);
    float sh = (float)luaL_checknumber(L, 9);
    
    render_texture_region(*tex, x, y, w, h, sx, sy, sw, sh);
    return 0;
}

// texture:draw_region_ex(x, y, w, h, src_x, src_y, src_w, src_h, angle, ox, oy, r, g, b, a?)
static int l_texture_draw_region_ex(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) return 0;
    
    float x = (float)luaL_checknumber(L, 2);
    float y = (float)luaL_checknumber(L, 3);
    float w = (float)luaL_checknumber(L, 4);
    float h = (float)luaL_checknumber(L, 5);
    float sx = (float)luaL_checknumber(L, 6);
    float sy = (float)luaL_checknumber(L, 7);
    float sw = (float)luaL_checknumber(L, 8);
    float sh = (float)luaL_checknumber(L, 9);
    float angle = (float)luaL_optnumber(L, 10, 0.0);
    float ox = (float)luaL_optnumber(L, 11, 0.5);
    float oy = (float)luaL_optnumber(L, 12, 0.5);
    float r = (float)luaL_optnumber(L, 13, 1.0);
    float g = (float)luaL_optnumber(L, 14, 1.0);
    float b = (float)luaL_optnumber(L, 15, 1.0);
    float a = (float)luaL_optnumber(L, 16, 1.0);
    
    render_texture_region_ex(*tex, x, y, w, h, sx, sy, sw, sh, angle, ox, oy, r, g, b, a);
    return 0;
}

// PudimBasicsGl.texture.flush() - flush pending texture draws
static int l_texture_flush(lua_State* L) {
    (void)L;
    texture_renderer_flush();
    return 0;
}

// Garbage collector
static int l_texture_gc(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (*tex) {
        texture_destroy(*tex);
        *tex = NULL;
    }
    return 0;
}

// Metatable methods
// tostring(texture) -> "Texture(64x64)", "Texture(320x180, target)"
static int l_texture_tostring(lua_State* L) {
    Texture** tex = check_texture(L, 1);
    if (!*tex) {
        lua_pushliteral(L, "Texture(destroyed)");
        return 1;
    }
    lua_pushfstring(L, "Texture(%dx%d%s%s)", (*tex)->width, (*tex)->height,
                    (*tex)->is_target ? ", target" : "",
                    texture_is_valid(*tex) ? "" : ", invalid: no window");
    return 1;
}

static const luaL_Reg texture_methods[] = {
    {"destroy", l_texture_destroy},
    {"is_valid", l_texture_is_valid},
    {"is_target", l_texture_is_target},
    {"set_filter", l_texture_set_filter},
    {"set_wrap", l_texture_set_wrap},
    {"draw_quad", l_texture_draw_quad},
    {"get_size", l_texture_get_size},
    {"get_width", l_texture_get_width},
    {"get_height", l_texture_get_height},
    {"draw", l_texture_draw},
    {"draw_tinted", l_texture_draw_tinted},
    {"draw_rotated", l_texture_draw_rotated},
    {"draw_ex", l_texture_draw_ex},
    {"draw_region", l_texture_draw_region},
    {"draw_region_ex", l_texture_draw_region_ex},
    {NULL, NULL}
};

// Module functions
static const luaL_Reg texture_functions[] = {
    {"load", l_texture_load},
    {"load_with_colorkey", l_texture_load_with_colorkey},
    {"create", l_texture_create},
    {"create_target", l_texture_create_target},
    {"flush", l_texture_flush},
    {NULL, NULL}
};

void lua_register_texture_api(lua_State* L) {
    // Create metatable for Texture objects
    luaL_newmetatable(L, TEXTURE_METATABLE);
    
    lua_pushstring(L, "__index");
    lua_pushvalue(L, -2);  // push metatable
    lua_settable(L, -3);   // metatable.__index = metatable
    
    lua_pushstring(L, "__gc");
    lua_pushcfunction(L, l_texture_gc);
    lua_settable(L, -3);

    lua_pushcfunction(L, l_texture_tostring);
    lua_setfield(L, -2, "__tostring");
    
    // Register methods
    luaL_setfuncs(L, texture_methods, 0);
    lua_pop(L, 1);
    
    // Create PudimBasicsGl.texture table
    lua_getglobal(L, "PudimBasicsGl");
    lua_newtable(L);
    luaL_setfuncs(L, texture_functions, 0);
    lua_setfield(L, -2, "texture");
    lua_pop(L, 1);
    
    // NOTE: the texture renderer's GL objects are created lazily per context
}
