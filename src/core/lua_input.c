#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#define GLFW_INCLUDE_NONE
#include <GLFW/glfw3.h>
#include "../platform/window.h"
#include <string.h>
#include <stdio.h>

// Get active window from lua_window.c
extern Window* pudim_get_active_window(void);

static Window* get_window(void) {
    return pudim_get_active_window();
}

static int key_flags(lua_State* L) {
    int key = (int)luaL_checkinteger(L, 1);
    Window* win = get_window();
    return win ? input_state_key_flags(&win->input, key) : 0;
}

static int mouse_flags(lua_State* L) {
    int button = (int)luaL_checkinteger(L, 1);
    Window* win = get_window();
    return win ? input_state_mouse_flags(&win->input, button) : 0;
}

// pudim.input.is_key_pressed(key) -> boolean  (held down now)
static int l_input_is_key_pressed(lua_State* L) {
    lua_pushboolean(L, (key_flags(L) & INPUT_DOWN) != 0);
    return 1;
}

// pudim.input.is_key_released(key) -> boolean  (not held down)
static int l_input_is_key_released(lua_State* L) {
    lua_pushboolean(L, (key_flags(L) & INPUT_DOWN) == 0);
    return 1;
}

// pudim.input.is_key_just_pressed(key) -> boolean  (went down this frame)
static int l_input_is_key_just_pressed(lua_State* L) {
    lua_pushboolean(L, (key_flags(L) & INPUT_PRESSED) != 0);
    return 1;
}

// pudim.input.is_key_just_released(key) -> boolean  (went up this frame)
static int l_input_is_key_just_released(lua_State* L) {
    lua_pushboolean(L, (key_flags(L) & INPUT_RELEASED) != 0);
    return 1;
}

// pudim.input.is_key_repeated(key) -> boolean  (pressed or OS auto-repeat this frame)
static int l_input_is_key_repeated(lua_State* L) {
    lua_pushboolean(L, (key_flags(L) & (INPUT_PRESSED | INPUT_REPEATED)) != 0);
    return 1;
}

// pudim.input.is_mouse_button_pressed(button) -> boolean
static int l_input_is_mouse_button_pressed(lua_State* L) {
    lua_pushboolean(L, (mouse_flags(L) & INPUT_DOWN) != 0);
    return 1;
}

// pudim.input.is_mouse_button_just_pressed(button) -> boolean
static int l_input_is_mouse_button_just_pressed(lua_State* L) {
    lua_pushboolean(L, (mouse_flags(L) & INPUT_PRESSED) != 0);
    return 1;
}

// pudim.input.is_mouse_button_just_released(button) -> boolean
static int l_input_is_mouse_button_just_released(lua_State* L) {
    lua_pushboolean(L, (mouse_flags(L) & INPUT_RELEASED) != 0);
    return 1;
}

// pudim.input.get_scroll() -> dx, dy  (wheel/touchpad movement this frame)
static int l_input_get_scroll(lua_State* L) {
    Window* win = get_window();
    lua_pushnumber(L, win ? win->input.scroll_x : 0.0);
    lua_pushnumber(L, win ? win->input.scroll_y : 0.0);
    return 2;
}

// pudim.input.get_text() -> string  (UTF-8 text typed this frame, "" if none)
static int l_input_get_text(lua_State* L) {
    Window* win = get_window();
    if (win) lua_pushlstring(L, win->input.text, (size_t)win->input.text_len);
    else lua_pushliteral(L, "");
    return 1;
}

// ── Synthetic input (tests, replays, on-screen controls) ──────────────────

static int action_arg(lua_State* L, int idx) {
    if (lua_type(L, idx) == LUA_TSTRING) {
        const char* a = lua_tostring(L, idx);
        if (strcmp(a, "repeat") == 0) return GLFW_REPEAT;
        if (strcmp(a, "press") == 0) return GLFW_PRESS;
        if (strcmp(a, "release") == 0) return GLFW_RELEASE;
        luaL_argerror(L, idx, "expected boolean, 'press', 'release' or 'repeat'");
    }
    return lua_toboolean(L, idx) ? GLFW_PRESS : GLFW_RELEASE;
}

// pudim.input.inject_key(key, down|"repeat")
static int l_input_inject_key(lua_State* L) {
    int key = (int)luaL_checkinteger(L, 1);
    window_inject_key(get_window(), key, action_arg(L, 2));
    return 0;
}

// pudim.input.inject_mouse_button(button, down)
static int l_input_inject_mouse_button(lua_State* L) {
    int button = (int)luaL_checkinteger(L, 1);
    window_inject_mouse_button(get_window(), button, action_arg(L, 2));
    return 0;
}

// pudim.input.inject_scroll(dx, dy)
static int l_input_inject_scroll(lua_State* L) {
    window_inject_scroll(get_window(), luaL_checknumber(L, 1), luaL_optnumber(L, 2, 0));
    return 0;
}

// pudim.input.inject_text(utf8)
static int l_input_inject_text(lua_State* L) {
    size_t len;
    const char* str = luaL_checklstring(L, 1, &len);
    window_inject_text(get_window(), str, len);
    return 0;
}

// ── Gamepads (ids start at 1) ───────────────────────────────────────────

static int pad_id(lua_State* L) {
    return (int)luaL_optinteger(L, 1, 1) - 1;
}

// pudim.input.get_gamepads() -> { id, ... }
static int l_input_get_gamepads(lua_State* L) {
    lua_newtable(L);
    int n = 0;
    for (int id = 0; id <= GLFW_JOYSTICK_LAST; id++) {
        if (input_gamepad_connected(id)) {
            lua_pushinteger(L, id + 1);
            lua_rawseti(L, -2, ++n);
        }
    }
    return 1;
}

// pudim.input.is_gamepad_connected(id) -> boolean
static int l_input_is_gamepad_connected(lua_State* L) {
    lua_pushboolean(L, input_gamepad_connected(pad_id(L)));
    return 1;
}

// pudim.input.get_gamepad_name(id) -> string|nil
static int l_input_get_gamepad_name(lua_State* L) {
    const char* name = input_gamepad_name(pad_id(L));
    if (name) lua_pushstring(L, name);
    else lua_pushnil(L);
    return 1;
}

// pudim.input.get_gamepad_axis(id, axis) -> number (-1..1; triggers -1..1)
static int l_input_get_gamepad_axis(lua_State* L) {
    int id = pad_id(L);
    int axis = (int)luaL_checkinteger(L, 2);
    lua_pushnumber(L, input_gamepad_axis(id, axis));
    return 1;
}

static int pad_button_flags(lua_State* L) {
    int id = pad_id(L);
    int button = (int)luaL_checkinteger(L, 2);
    return input_gamepad_button_flags(id, button);
}

// pudim.input.is_gamepad_button_pressed(id, button) -> boolean
static int l_input_is_gamepad_button_pressed(lua_State* L) {
    lua_pushboolean(L, (pad_button_flags(L) & INPUT_DOWN) != 0);
    return 1;
}

// pudim.input.is_gamepad_button_just_pressed(id, button) -> boolean
static int l_input_is_gamepad_button_just_pressed(lua_State* L) {
    lua_pushboolean(L, (pad_button_flags(L) & INPUT_PRESSED) != 0);
    return 1;
}

// pudim.input.is_gamepad_button_just_released(id, button) -> boolean
static int l_input_is_gamepad_button_just_released(lua_State* L) {
    lua_pushboolean(L, (pad_button_flags(L) & INPUT_RELEASED) != 0);
    return 1;
}

// pudim.input.get_mouse_position() -> x, y
static int l_input_get_mouse_position(lua_State* L) {
    double x, y;
    window_get_mouse_position(get_window(), &x, &y);
    lua_pushnumber(L, x);
    lua_pushnumber(L, y);
    return 2;
}

// pudim.input.set_mouse_position(x, y)  -- moves the OS cursor
static int l_input_set_mouse_position(lua_State* L) {
    double x = luaL_checknumber(L, 1);
    double y = luaL_checknumber(L, 2);
    Window* win = get_window();
    if (win && win->handle) {
        glfwSetCursorPos(win->handle, x, y);
        window_inject_mouse_position(win, x, y);
    }
    return 0;
}

// pudim.input.inject_mouse_position(x, y)  -- as if the mouse moved there
static int l_input_inject_mouse_position(lua_State* L) {
    double x = luaL_checknumber(L, 1);
    double y = luaL_checknumber(L, 2);
    window_inject_mouse_position(get_window(), x, y);
    return 0;
}

// pudim.input.set_cursor_visible(visible)
static int l_input_set_cursor_visible(lua_State* L) {
    int visible = lua_toboolean(L, 1);
    Window* win = get_window();
    if (win && win->handle) {
        glfwSetInputMode(win->handle, GLFW_CURSOR, 
                         visible ? GLFW_CURSOR_NORMAL : GLFW_CURSOR_HIDDEN);
    }
    return 0;
}

// pudim.input.set_cursor_locked(locked)
static int l_input_set_cursor_locked(lua_State* L) {
    int locked = lua_toboolean(L, 1);
    Window* win = get_window();
    if (win && win->handle) {
        glfwSetInputMode(win->handle, GLFW_CURSOR, 
                         locked ? GLFW_CURSOR_DISABLED : GLFW_CURSOR_NORMAL);
    }
    return 0;
}

static const luaL_Reg input_funcs[] = {
    {"is_key_pressed", l_input_is_key_pressed},
    {"is_key_released", l_input_is_key_released},
    {"is_key_just_pressed", l_input_is_key_just_pressed},
    {"is_key_just_released", l_input_is_key_just_released},
    {"is_key_repeated", l_input_is_key_repeated},
    {"is_mouse_button_pressed", l_input_is_mouse_button_pressed},
    {"is_mouse_button_just_pressed", l_input_is_mouse_button_just_pressed},
    {"is_mouse_button_just_released", l_input_is_mouse_button_just_released},
    {"get_scroll", l_input_get_scroll},
    {"get_text", l_input_get_text},
    {"inject_key", l_input_inject_key},
    {"inject_mouse_button", l_input_inject_mouse_button},
    {"inject_scroll", l_input_inject_scroll},
    {"inject_mouse_position", l_input_inject_mouse_position},
    {"inject_text", l_input_inject_text},
    {"get_gamepads", l_input_get_gamepads},
    {"is_gamepad_connected", l_input_is_gamepad_connected},
    {"get_gamepad_name", l_input_get_gamepad_name},
    {"get_gamepad_axis", l_input_get_gamepad_axis},
    {"is_gamepad_button_pressed", l_input_is_gamepad_button_pressed},
    {"is_gamepad_button_just_pressed", l_input_is_gamepad_button_just_pressed},
    {"is_gamepad_button_just_released", l_input_is_gamepad_button_just_released},
    {"get_mouse_position", l_input_get_mouse_position},
    {"set_mouse_position", l_input_set_mouse_position},
    {"set_cursor_visible", l_input_set_cursor_visible},
    {"set_cursor_locked", l_input_set_cursor_locked},
    {NULL, NULL}
};

void lua_register_input_api(lua_State* L) {
    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }
    
    // Create input subtable
    lua_newtable(L);
    luaL_setfuncs(L, input_funcs, 0);
    
    // Add key constants
    lua_pushinteger(L, GLFW_KEY_SPACE); lua_setfield(L, -2, "KEY_SPACE");
    lua_pushinteger(L, GLFW_KEY_ESCAPE); lua_setfield(L, -2, "KEY_ESCAPE");
    lua_pushinteger(L, GLFW_KEY_ENTER); lua_setfield(L, -2, "KEY_ENTER");
    lua_pushinteger(L, GLFW_KEY_TAB); lua_setfield(L, -2, "KEY_TAB");
    lua_pushinteger(L, GLFW_KEY_BACKSPACE); lua_setfield(L, -2, "KEY_BACKSPACE");
    
    lua_pushinteger(L, GLFW_KEY_DELETE); lua_setfield(L, -2, "KEY_DELETE");
    lua_pushinteger(L, GLFW_KEY_INSERT); lua_setfield(L, -2, "KEY_INSERT");
    lua_pushinteger(L, GLFW_KEY_HOME); lua_setfield(L, -2, "KEY_HOME");
    lua_pushinteger(L, GLFW_KEY_END); lua_setfield(L, -2, "KEY_END");
    lua_pushinteger(L, GLFW_KEY_PAGE_UP); lua_setfield(L, -2, "KEY_PAGE_UP");
    lua_pushinteger(L, GLFW_KEY_PAGE_DOWN); lua_setfield(L, -2, "KEY_PAGE_DOWN");
    lua_pushinteger(L, GLFW_KEY_KP_ENTER); lua_setfield(L, -2, "KEY_KP_ENTER");
    lua_pushinteger(L, GLFW_KEY_LEFT_SUPER); lua_setfield(L, -2, "KEY_LEFT_SUPER");
    lua_pushinteger(L, GLFW_KEY_RIGHT_SUPER); lua_setfield(L, -2, "KEY_RIGHT_SUPER");

    // Arrow keys
    lua_pushinteger(L, GLFW_KEY_UP); lua_setfield(L, -2, "KEY_UP");
    lua_pushinteger(L, GLFW_KEY_DOWN); lua_setfield(L, -2, "KEY_DOWN");
    lua_pushinteger(L, GLFW_KEY_LEFT); lua_setfield(L, -2, "KEY_LEFT");
    lua_pushinteger(L, GLFW_KEY_RIGHT); lua_setfield(L, -2, "KEY_RIGHT");
    
    // WASD
    lua_pushinteger(L, GLFW_KEY_W); lua_setfield(L, -2, "KEY_W");
    lua_pushinteger(L, GLFW_KEY_A); lua_setfield(L, -2, "KEY_A");
    lua_pushinteger(L, GLFW_KEY_S); lua_setfield(L, -2, "KEY_S");
    lua_pushinteger(L, GLFW_KEY_D); lua_setfield(L, -2, "KEY_D");
    
    // Function keys F1-F12
    for (int i = 1; i <= 12; i++) {
        char name[16];
        snprintf(name, sizeof(name), "KEY_F%d", i);
        lua_pushinteger(L, GLFW_KEY_F1 + i - 1);
        lua_setfield(L, -2, name);
    }

    // Modifiers
    lua_pushinteger(L, GLFW_KEY_LEFT_SHIFT); lua_setfield(L, -2, "KEY_LEFT_SHIFT");
    lua_pushinteger(L, GLFW_KEY_RIGHT_SHIFT); lua_setfield(L, -2, "KEY_RIGHT_SHIFT");
    lua_pushinteger(L, GLFW_KEY_LEFT_CONTROL); lua_setfield(L, -2, "KEY_LEFT_CTRL");
    lua_pushinteger(L, GLFW_KEY_RIGHT_CONTROL); lua_setfield(L, -2, "KEY_RIGHT_CTRL");
    lua_pushinteger(L, GLFW_KEY_LEFT_ALT); lua_setfield(L, -2, "KEY_LEFT_ALT");
    lua_pushinteger(L, GLFW_KEY_RIGHT_ALT); lua_setfield(L, -2, "KEY_RIGHT_ALT");
    
    // Number keys
    for (int i = 0; i <= 9; i++) {
        char name[16];
        snprintf(name, sizeof(name), "KEY_%d", i);
        lua_pushinteger(L, GLFW_KEY_0 + i);
        lua_setfield(L, -2, name);
    }
    
    // Letter keys (A-Z)
    for (int i = 0; i < 26; i++) {
        char name[16];
        snprintf(name, sizeof(name), "KEY_%c", 'A' + i);
        lua_pushinteger(L, GLFW_KEY_A + i);
        lua_setfield(L, -2, name);
    }
    
    // Mouse buttons
    lua_pushinteger(L, GLFW_MOUSE_BUTTON_LEFT); lua_setfield(L, -2, "MOUSE_LEFT");
    lua_pushinteger(L, GLFW_MOUSE_BUTTON_RIGHT); lua_setfield(L, -2, "MOUSE_RIGHT");
    lua_pushinteger(L, GLFW_MOUSE_BUTTON_MIDDLE); lua_setfield(L, -2, "MOUSE_MIDDLE");
    lua_pushinteger(L, GLFW_MOUSE_BUTTON_4); lua_setfield(L, -2, "MOUSE_4");
    lua_pushinteger(L, GLFW_MOUSE_BUTTON_5); lua_setfield(L, -2, "MOUSE_5");

    // Gamepad buttons (Xbox layout names; PlayStation aliases)
    static const struct { const char* name; int value; } pad_consts[] = {
        {"GAMEPAD_A", GLFW_GAMEPAD_BUTTON_A}, {"GAMEPAD_B", GLFW_GAMEPAD_BUTTON_B},
        {"GAMEPAD_X", GLFW_GAMEPAD_BUTTON_X}, {"GAMEPAD_Y", GLFW_GAMEPAD_BUTTON_Y},
        {"GAMEPAD_CROSS", GLFW_GAMEPAD_BUTTON_CROSS}, {"GAMEPAD_CIRCLE", GLFW_GAMEPAD_BUTTON_CIRCLE},
        {"GAMEPAD_SQUARE", GLFW_GAMEPAD_BUTTON_SQUARE}, {"GAMEPAD_TRIANGLE", GLFW_GAMEPAD_BUTTON_TRIANGLE},
        {"GAMEPAD_LEFT_BUMPER", GLFW_GAMEPAD_BUTTON_LEFT_BUMPER},
        {"GAMEPAD_RIGHT_BUMPER", GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER},
        {"GAMEPAD_BACK", GLFW_GAMEPAD_BUTTON_BACK}, {"GAMEPAD_START", GLFW_GAMEPAD_BUTTON_START},
        {"GAMEPAD_GUIDE", GLFW_GAMEPAD_BUTTON_GUIDE},
        {"GAMEPAD_LEFT_THUMB", GLFW_GAMEPAD_BUTTON_LEFT_THUMB},
        {"GAMEPAD_RIGHT_THUMB", GLFW_GAMEPAD_BUTTON_RIGHT_THUMB},
        {"GAMEPAD_DPAD_UP", GLFW_GAMEPAD_BUTTON_DPAD_UP}, {"GAMEPAD_DPAD_RIGHT", GLFW_GAMEPAD_BUTTON_DPAD_RIGHT},
        {"GAMEPAD_DPAD_DOWN", GLFW_GAMEPAD_BUTTON_DPAD_DOWN}, {"GAMEPAD_DPAD_LEFT", GLFW_GAMEPAD_BUTTON_DPAD_LEFT},
        {"GAMEPAD_AXIS_LEFT_X", GLFW_GAMEPAD_AXIS_LEFT_X}, {"GAMEPAD_AXIS_LEFT_Y", GLFW_GAMEPAD_AXIS_LEFT_Y},
        {"GAMEPAD_AXIS_RIGHT_X", GLFW_GAMEPAD_AXIS_RIGHT_X}, {"GAMEPAD_AXIS_RIGHT_Y", GLFW_GAMEPAD_AXIS_RIGHT_Y},
        {"GAMEPAD_AXIS_LEFT_TRIGGER", GLFW_GAMEPAD_AXIS_LEFT_TRIGGER},
        {"GAMEPAD_AXIS_RIGHT_TRIGGER", GLFW_GAMEPAD_AXIS_RIGHT_TRIGGER},
    };
    for (size_t i = 0; i < sizeof(pad_consts) / sizeof(pad_consts[0]); i++) {
        lua_pushinteger(L, pad_consts[i].value);
        lua_setfield(L, -2, pad_consts[i].name);
    }
    
    lua_setfield(L, -2, "input");
    
    lua_pop(L, 1);
}
