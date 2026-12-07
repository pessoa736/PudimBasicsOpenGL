// Lua binding for the UI immediate-mode GUI module
// Exposes PudimBasicsGl.ui.* functions.
//
// Every widget accepts either positional arguments (the original API) or a
// single options table. Coordinates that are omitted (nil) are taken from the
// current layout (ui.begin_layout).

#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <math.h>
#include <stddef.h>
#include <string.h>

#include "../render/ui.h"
#include "../render/text.h"

#define FONT_METATABLE "PudimBasicsGl.Font"
#define UI_MODULE_KEY "PudimBasicsGl.ui_module"

// Helper to get Font* from userdata at stack index
static Font* get_font(lua_State* L, int idx) {
    Font** udata = (Font**)luaL_checkudata(L, idx, FONT_METATABLE);
    if (!udata || !*udata) {
        luaL_error(L, "Font has been destroyed");
    }
    return *udata;
}

// First real argument: skips the module itself for ui:func(...) calls
static int first_arg(lua_State* L) {
    if (!lua_istable(L, 1)) return 1;
    lua_getfield(L, LUA_REGISTRYINDEX, UI_MODULE_KEY);
    int is_module = lua_rawequal(L, 1, -1);
    lua_pop(L, 1);
    return is_module ? 2 : 1;
}

// ── Argument helpers ───────────────────────────────────────────────────────

static float opt_float_at(lua_State* L, int idx) {
    return lua_isnoneornil(L, idx) ? NAN : (float)luaL_checknumber(L, idx);
}

static float field_float(lua_State* L, int tbl, const char* key, float def) {
    lua_getfield(L, tbl, key);
    float v = def;
    if (!lua_isnil(L, -1)) {
        if (!lua_isnumber(L, -1)) luaL_error(L, "option '%s' must be a number", key);
        v = (float)lua_tonumber(L, -1);
    }
    lua_pop(L, 1);
    return v;
}

// String field: returned pointer stays valid while the options table is alive
static const char* field_string(lua_State* L, int tbl, const char* key, const char* def) {
    lua_getfield(L, tbl, key);
    const char* v = def;
    if (!lua_isnil(L, -1)) {
        if (!lua_isstring(L, -1)) luaL_error(L, "option '%s' must be a string", key);
        v = lua_tostring(L, -1);
    }
    lua_pop(L, 1);
    return v;
}

static int field_bool(lua_State* L, int tbl, const char* key, int def) {
    lua_getfield(L, tbl, key);
    int v = lua_isnil(L, -1) ? def : lua_toboolean(L, -1);
    lua_pop(L, 1);
    return v;
}

// Color as {r, g, b, a?} or {r=, g=, b=, a=?}
static int read_color(lua_State* L, int idx, Color* out) {
    if (!lua_istable(L, idx)) return 0;
    idx = lua_absindex(L, idx);
    float c[4] = {0, 0, 0, 1};
    static const char* names[4] = {"r", "g", "b", "a"};
    for (int i = 0; i < 4; i++) {
        if (lua_rawgeti(L, idx, i + 1) == LUA_TNIL) {
            lua_pop(L, 1);
            lua_getfield(L, idx, names[i]);
        }
        if (!lua_isnil(L, -1)) c[i] = (float)lua_tonumber(L, -1);
        lua_pop(L, 1);
    }
    *out = (Color){c[0], c[1], c[2], c[3]};
    return 1;
}

static void field_color(lua_State* L, int tbl, const char* key, Color* inout) {
    lua_getfield(L, tbl, key);
    if (!lua_isnil(L, -1) && !read_color(L, -1, inout)) {
        luaL_error(L, "option '%s' must be a color table {r, g, b, a?}", key);
    }
    lua_pop(L, 1);
}

static const char* required_id(lua_State* L, int tbl) {
    const char* id = field_string(L, tbl, "id", NULL);
    if (!id) luaL_error(L, "option 'id' (string) is required");
    return id;
}

// Fills missing coordinates: from the layout when x/y are missing, else
// default sizes. Raises a Lua error when there is nowhere to put the widget.
static void resolve_rect(lua_State* L, float* x, float* y, float* w, float* h, float def_w, float def_h) {
    if (isnan(*x) || isnan(*y)) {
        float rw = isnan(*w) ? 0.0f : *w;
        float rh = isnan(*h) ? 0.0f : *h;
        if (!ui_layout_next(rw, rh, x, y, w, h)) {
            luaL_error(L, "no position given and no ui.begin_layout() is active");
        }
        return;
    }
    if (isnan(*w)) *w = def_w;
    if (isnan(*h)) *h = def_h;
}

// Registry reference to the Font userdata used by the UI. Keeping it in the
// registry stops the garbage collector from freeing a font the UI still uses.
static int g_font_ref = LUA_NOREF;

// pudim.ui.set_font(font | nil)
static int l_ui_set_font(lua_State* L) {
    int arg = first_arg(L);

    Font* font = NULL;
    if (!lua_isnoneornil(L, arg)) {
        font = get_font(L, arg);
    }

    luaL_unref(L, LUA_REGISTRYINDEX, g_font_ref);
    g_font_ref = LUA_NOREF;
    if (font) {
        lua_pushvalue(L, arg);
        g_font_ref = luaL_ref(L, LUA_REGISTRYINDEX);
    }

    ui_set_font(font);
    return 0;
}

// pudim.ui.begin_frame()
static int l_ui_begin_frame(lua_State* L) {
    (void)L;
    ui_begin_frame();
    return 0;
}

// pudim.ui.end_frame()
static int l_ui_end_frame(lua_State* L) {
    (void)L;
    ui_end_frame();
    return 0;
}

// pudim.ui.label(text, x?, y?, r?, g?, b?, a?)
// pudim.ui.label{ text = "...", x?, y?, color? }
static int l_ui_label(lua_State* L) {
    int arg = first_arg(L);
    const char* text;
    float x, y, w = NAN, h = NAN;
    Color c = ui_theme()->text;
    if (lua_istable(L, arg)) {
        text = field_string(L, arg, "text", "");
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        field_color(L, arg, "color", &c);
    } else {
        text = luaL_checkstring(L, arg);
        x = opt_float_at(L, arg + 1);
        y = opt_float_at(L, arg + 2);
        c.r = (float)luaL_optnumber(L, arg + 3, c.r);
        c.g = (float)luaL_optnumber(L, arg + 4, c.g);
        c.b = (float)luaL_optnumber(L, arg + 5, c.b);
        c.a = (float)luaL_optnumber(L, arg + 6, c.a);
    }
    if (isnan(x) || isnan(y)) {
        // Layout slot: vertically centered in it
        resolve_rect(L, &x, &y, &w, &h, 0, 0);
        ui_label_in_box(text, x, y, h, c);
        return 0;
    }
    ui_label(text, x, y, c.r, c.g, c.b, c.a);
    return 0;
}

// pudim.ui.panel(title, x, y, w, h) -> content_x, content_y, content_w, content_h
// The returned rectangle is the area below the title bar, inside the padding
// (handy for ui.begin_layout).
static int l_ui_panel(lua_State* L) {
    int arg = first_arg(L);
    const char* title = NULL;
    float x, y, w, h;
    if (lua_istable(L, arg) && lua_type(L, arg + 1) != LUA_TNUMBER) {
        title = field_string(L, arg, "title", NULL);
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        w = field_float(L, arg, "w", NAN);
        h = field_float(L, arg, "h", NAN);
        if (isnan(x) || isnan(y) || isnan(w) || isnan(h)) return luaL_error(L, "panel needs x, y, w and h");
    } else {
        title = lua_isstring(L, arg) ? lua_tostring(L, arg) : NULL;
        x = (float)luaL_checknumber(L, arg + 1);
        y = (float)luaL_checknumber(L, arg + 2);
        w = (float)luaL_checknumber(L, arg + 3);
        h = (float)luaL_checknumber(L, arg + 4);
    }
    ui_panel(title, x, y, w, h);
    const UiTheme* t = ui_theme();
    float top = t->header_height > 0.0f ? t->header_height : 0.0f;
    lua_pushnumber(L, x + t->padding);
    lua_pushnumber(L, y + top + t->padding);
    lua_pushnumber(L, w - 2 * t->padding);
    lua_pushnumber(L, h - top - 2 * t->padding);
    return 4;
}

// pudim.ui.button(id, label, x?, y?, w?, h?, r?, g?, b?) -> clicked
// pudim.ui.button{ id, label, x?, y?, w?, h?, color? }
static int l_ui_button(lua_State* L) {
    int arg = first_arg(L);
    const char *id, *label;
    float x, y, w, h;
    Color c = ui_theme()->button;
    if (lua_istable(L, arg)) {
        id = required_id(L, arg);
        label = field_string(L, arg, "label", "");
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        w = field_float(L, arg, "w", NAN);
        h = field_float(L, arg, "h", NAN);
        field_color(L, arg, "color", &c);
    } else {
        id = luaL_checkstring(L, arg);
        label = luaL_optstring(L, arg + 1, "");
        x = opt_float_at(L, arg + 2);
        y = opt_float_at(L, arg + 3);
        w = opt_float_at(L, arg + 4);
        h = opt_float_at(L, arg + 5);
        c.r = (float)luaL_optnumber(L, arg + 6, c.r);
        c.g = (float)luaL_optnumber(L, arg + 7, c.g);
        c.b = (float)luaL_optnumber(L, arg + 8, c.b);
    }
    resolve_rect(L, &x, &y, &w, &h, 120.0f, ui_theme()->item_height);
    lua_pushboolean(L, ui_button(id, label, x, y, w, h, c.r, c.g, c.b));
    return 1;
}

// pudim.ui.slider(id, label, x, y, w, h, value, min, max) -> value
// pudim.ui.slider{ id, label?, value, min?, max?, step?, x?, y?, w?, h? }
static int l_ui_slider(lua_State* L) {
    int arg = first_arg(L);
    const char *id, *label;
    float x, y, w, h, val, mn, mx, step = 0.0f;
    if (lua_istable(L, arg)) {
        id = required_id(L, arg);
        label = field_string(L, arg, "label", NULL);
        val = field_float(L, arg, "value", 0.0f);
        mn = field_float(L, arg, "min", 0.0f);
        mx = field_float(L, arg, "max", 1.0f);
        step = field_float(L, arg, "step", 0.0f);
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        w = field_float(L, arg, "w", NAN);
        h = field_float(L, arg, "h", NAN);
    } else {
        id = luaL_checkstring(L, arg);
        label = lua_isstring(L, arg + 1) ? lua_tostring(L, arg + 1) : NULL;
        x = opt_float_at(L, arg + 2);
        y = opt_float_at(L, arg + 3);
        w = opt_float_at(L, arg + 4);
        h = opt_float_at(L, arg + 5);
        val = (float)luaL_checknumber(L, arg + 6);
        mn = (float)luaL_checknumber(L, arg + 7);
        mx = (float)luaL_checknumber(L, arg + 8);
    }
    resolve_rect(L, &x, &y, &w, &h, 200.0f, ui_theme()->item_height);
    lua_pushnumber(L, (double)ui_slider_ex(id, label, x, y, w, h, val, mn, mx, step));
    return 1;
}

// pudim.ui.checkbox(id, label, checked, x?, y?, size?) -> checked
// pudim.ui.checkbox{ id, label?, checked, x?, y?, w?, h? }
static int l_ui_checkbox(lua_State* L) {
    int arg = first_arg(L);
    const char *id, *label;
    int checked;
    float x, y, w = NAN, h;
    if (lua_istable(L, arg)) {
        id = required_id(L, arg);
        label = field_string(L, arg, "label", "");
        checked = field_bool(L, arg, "checked", 0);
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        w = field_float(L, arg, "w", NAN);
        h = field_float(L, arg, "h", NAN);
    } else {
        id = luaL_checkstring(L, arg);
        label = luaL_optstring(L, arg + 1, "");
        checked = lua_toboolean(L, arg + 2);
        x = opt_float_at(L, arg + 3);
        y = opt_float_at(L, arg + 4);
        h = opt_float_at(L, arg + 5);
    }
    float def_h = isnan(h) ? 20.0f : h;
    resolve_rect(L, &x, &y, &w, &h, ui_checkbox_width(label, def_h), def_h);
    lua_pushboolean(L, ui_checkbox(id, label, x, y, w, h, checked));
    return 1;
}

// pudim.ui.text_input(id, text, x?, y?, w?, h?) -> text, changed, submitted
// pudim.ui.text_input{ id, text, placeholder?, max_length?, x?, y?, w?, h? }
// Typing goes to the focused input (click it or Tab to it). Enter submits,
// Escape or a click elsewhere drops the focus, Ctrl+V pastes.
static int l_ui_text_input(lua_State* L) {
    int arg = first_arg(L);
    const char *id, *text, *placeholder = NULL;
    float x, y, w, h;
    int max_len = 256;
    if (lua_istable(L, arg)) {
        id = required_id(L, arg);
        text = field_string(L, arg, "text", "");
        placeholder = field_string(L, arg, "placeholder", NULL);
        max_len = (int)field_float(L, arg, "max_length", 256.0f);
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        w = field_float(L, arg, "w", NAN);
        h = field_float(L, arg, "h", NAN);
    } else {
        id = luaL_checkstring(L, arg);
        text = luaL_optstring(L, arg + 1, "");
        x = opt_float_at(L, arg + 2);
        y = opt_float_at(L, arg + 3);
        w = opt_float_at(L, arg + 4);
        h = opt_float_at(L, arg + 5);
    }
    resolve_rect(L, &x, &y, &w, &h, 200.0f, ui_theme()->item_height);

    char buf[4096];
    if (max_len <= 0 || max_len > (int)sizeof(buf) - 1) max_len = (int)sizeof(buf) - 1;
    int submitted = 0;
    int changed = ui_text_input(id, text, x, y, w, h, placeholder, max_len, buf, sizeof(buf), &submitted);
    lua_pushstring(L, buf);
    lua_pushboolean(L, changed);
    lua_pushboolean(L, submitted);
    return 3;
}

// ── Layout ─────────────────────────────────────────────────────────────────

// pudim.ui.begin_layout(x?, y?, w?, options?)  /  pudim.ui.begin_layout{ ... }
// options: direction = "column" (default) | "row", spacing, item_height,
// item_width, columns. Without x/y the layout fills the next slot of the
// enclosing layout (nesting).
static int l_ui_begin_layout(lua_State* L) {
    int arg = first_arg(L);
    float x = NAN, y = NAN, w = NAN;
    int opts = 0;
    if (lua_istable(L, arg)) {
        opts = arg;
        x = field_float(L, arg, "x", NAN);
        y = field_float(L, arg, "y", NAN);
        w = field_float(L, arg, "w", NAN);
    } else {
        x = opt_float_at(L, arg);
        y = opt_float_at(L, arg + 1);
        w = opt_float_at(L, arg + 2);
        if (lua_istable(L, arg + 3)) opts = arg + 3;
        else if (!lua_isnoneornil(L, arg + 3)) luaL_argerror(L, arg + 3, "options table expected");
    }
    UiDirection dir = UI_COLUMN;
    float spacing = -1.0f, item_h = 0.0f, item_w = 0.0f;
    int columns = 0;
    if (opts) {
        static const char* const dirs[] = {"column", "row", NULL};
        lua_getfield(L, opts, "direction");
        if (!lua_isnil(L, -1)) dir = (UiDirection)luaL_checkoption(L, -1, NULL, dirs);
        lua_pop(L, 1);
        spacing = field_float(L, opts, "spacing", -1.0f);
        item_h = field_float(L, opts, "item_height", 0.0f);
        item_w = field_float(L, opts, "item_width", 0.0f);
        columns = (int)field_float(L, opts, "columns", 0.0f);
    }
    if ((isnan(x) || isnan(y)) && !ui_layout_active()) {
        return luaL_error(L, "begin_layout needs x and y (or an enclosing layout)");
    }
    if (!ui_layout_begin(x, y, w, dir, spacing, item_h, item_w, columns)) {
        return luaL_error(L, "too many nested layouts");
    }
    return 0;
}

// pudim.ui.end_layout() -> used_width, used_height
static int l_ui_end_layout(lua_State* L) {
    float w, h;
    if (!ui_layout_end(&w, &h)) return luaL_error(L, "end_layout without begin_layout");
    lua_pushnumber(L, w);
    lua_pushnumber(L, h);
    return 2;
}

// pudim.ui.layout_next(w?, h?) -> x, y, w, h   (a slot for custom drawing)
static int l_ui_layout_next(lua_State* L) {
    int arg = first_arg(L);
    float x, y, w, h;
    if (!ui_layout_next((float)luaL_optnumber(L, arg, 0), (float)luaL_optnumber(L, arg + 1, 0), &x, &y, &w, &h)) {
        return luaL_error(L, "layout_next without begin_layout");
    }
    lua_pushnumber(L, x);
    lua_pushnumber(L, y);
    lua_pushnumber(L, w);
    lua_pushnumber(L, h);
    return 4;
}

// pudim.ui.spacer(size?)  -- empty space in the current layout
static int l_ui_spacer(lua_State* L) {
    int arg = first_arg(L);
    float size = (float)luaL_optnumber(L, arg, ui_theme()->spacing);
    float x, y, w, h;
    if (!ui_layout_next(size, size, &x, &y, &w, &h)) return luaL_error(L, "spacer without begin_layout");
    return 0;
}

// ── Focus ──────────────────────────────────────────────────────────────────

// pudim.ui.get_focus() -> id | nil
static int l_ui_get_focus(lua_State* L) {
    const char* id = ui_get_focus();
    if (id) lua_pushstring(L, id);
    else lua_pushnil(L);
    return 1;
}

// pudim.ui.set_focus(id | nil)
static int l_ui_set_focus(lua_State* L) {
    int arg = first_arg(L);
    ui_set_focus(lua_isnoneornil(L, arg) ? NULL : luaL_checkstring(L, arg));
    return 0;
}

// pudim.ui.wants_keyboard() -> boolean  (a text input is focused: ignore game keys)
static int l_ui_wants_keyboard(lua_State* L) {
    lua_pushboolean(L, ui_wants_keyboard());
    return 1;
}

// ── Theme ──────────────────────────────────────────────────────────────────

static const struct { const char* name; size_t offset; } THEME_COLORS[] = {
    {"panel_bg", offsetof(UiTheme, panel_bg)},
    {"panel_header", offsetof(UiTheme, panel_header)},
    {"panel_border", offsetof(UiTheme, panel_border)},
    {"title_text", offsetof(UiTheme, title_text)},
    {"text", offsetof(UiTheme, text)},
    {"text_muted", offsetof(UiTheme, text_muted)},
    {"button", offsetof(UiTheme, button)},
    {"button_text", offsetof(UiTheme, button_text)},
    {"border", offsetof(UiTheme, border)},
    {"slider_bg", offsetof(UiTheme, slider_bg)},
    {"slider_fill", offsetof(UiTheme, slider_fill)},
    {"slider_fill_active", offsetof(UiTheme, slider_fill_active)},
    {"input_bg", offsetof(UiTheme, input_bg)},
    {"accent", offsetof(UiTheme, accent)},
};

static const struct { const char* name; size_t offset; } THEME_NUMBERS[] = {
    {"header_height", offsetof(UiTheme, header_height)},
    {"padding", offsetof(UiTheme, padding)},
    {"spacing", offsetof(UiTheme, spacing)},
    {"item_height", offsetof(UiTheme, item_height)},
    {"corner_radius", offsetof(UiTheme, corner_radius)},
};

#define COUNT(a) (sizeof(a) / sizeof((a)[0]))

// pudim.ui.set_theme(table | nil)
// Changes only the given keys; nil restores the default theme.
static int l_ui_set_theme(lua_State* L) {
    int arg = first_arg(L);
    if (lua_isnoneornil(L, arg)) {
        ui_theme_reset();
        return 0;
    }
    luaL_checktype(L, arg, LUA_TTABLE);
    UiTheme next = *ui_theme();
    char* base = (char*)&next;
    // Reject unknown keys (typos would otherwise be silently ignored)
    lua_pushnil(L);
    while (lua_next(L, arg)) {
        lua_pop(L, 1);
        const char* key = lua_type(L, -1) == LUA_TSTRING ? lua_tostring(L, -1) : NULL;
        int known = 0;
        for (size_t i = 0; key && i < COUNT(THEME_COLORS); i++) known |= strcmp(key, THEME_COLORS[i].name) == 0;
        for (size_t i = 0; key && i < COUNT(THEME_NUMBERS); i++) known |= strcmp(key, THEME_NUMBERS[i].name) == 0;
        if (!known) {
            lua_pop(L, 1);
            return luaL_error(L, "unknown theme key '%s'", key ? key : "?");
        }
    }
    for (size_t i = 0; i < COUNT(THEME_COLORS); i++) {
        field_color(L, arg, THEME_COLORS[i].name, (Color*)(base + THEME_COLORS[i].offset));
    }
    for (size_t i = 0; i < COUNT(THEME_NUMBERS); i++) {
        float* f = (float*)(base + THEME_NUMBERS[i].offset);
        *f = field_float(L, arg, THEME_NUMBERS[i].name, *f);
    }
    *ui_theme() = next;
    return 0;
}

// pudim.ui.get_theme() -> table (a copy; change it with set_theme)
static int l_ui_get_theme(lua_State* L) {
    const char* base = (const char*)ui_theme();
    lua_newtable(L);
    for (size_t i = 0; i < COUNT(THEME_COLORS); i++) {
        const Color* c = (const Color*)(base + THEME_COLORS[i].offset);
        lua_createtable(L, 4, 0);
        lua_pushnumber(L, c->r); lua_rawseti(L, -2, 1);
        lua_pushnumber(L, c->g); lua_rawseti(L, -2, 2);
        lua_pushnumber(L, c->b); lua_rawseti(L, -2, 3);
        lua_pushnumber(L, c->a); lua_rawseti(L, -2, 4);
        lua_setfield(L, -2, THEME_COLORS[i].name);
    }
    for (size_t i = 0; i < COUNT(THEME_NUMBERS); i++) {
        lua_pushnumber(L, *(const float*)(base + THEME_NUMBERS[i].offset));
        lua_setfield(L, -2, THEME_NUMBERS[i].name);
    }
    return 1;
}

static const luaL_Reg ui_funcs[] = {
    {"set_font",       l_ui_set_font},
    {"begin_frame",    l_ui_begin_frame},
    {"end_frame",      l_ui_end_frame},
    {"label",          l_ui_label},
    {"panel",          l_ui_panel},
    {"button",         l_ui_button},
    {"slider",         l_ui_slider},
    {"checkbox",       l_ui_checkbox},
    {"text_input",     l_ui_text_input},
    {"begin_layout",   l_ui_begin_layout},
    {"end_layout",     l_ui_end_layout},
    {"layout_next",    l_ui_layout_next},
    {"spacer",         l_ui_spacer},
    {"get_focus",      l_ui_get_focus},
    {"set_focus",      l_ui_set_focus},
    {"wants_keyboard", l_ui_wants_keyboard},
    {"set_theme",      l_ui_set_theme},
    {"get_theme",      l_ui_get_theme},
    {NULL, NULL}
};

void lua_register_ui_api(lua_State* L) {
    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }
    lua_newtable(L);
    luaL_setfuncs(L, ui_funcs, 0);
    lua_pushvalue(L, -1);
    lua_setfield(L, LUA_REGISTRYINDEX, UI_MODULE_KEY);
    lua_setfield(L, -2, "ui");
    lua_pop(L, 1);
}
