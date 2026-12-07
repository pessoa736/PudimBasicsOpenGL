// UI — Immediate Mode GUI system for PudimBasicsGl
// Panels, labels, buttons, sliders, checkboxes and text inputs drawn with the
// engine's primitive and text renderers. Mouse/keyboard come from the current
// window's input state (see platform/input.h), so window.poll_events() must
// run once per frame. Supports themes, automatic layouts and keyboard focus.

#include "ui.h"
#include "renderer.h"
#include "text.h"
#include "../platform/window.h"

#define GLFW_INCLUDE_NONE
#include <GLFW/glfw3.h>

#include <math.h>
#include <string.h>
#include <stdio.h>

// Get active window from lua_window.c
extern Window* pudim_get_active_window(void);

// ---------------------------------------------------------------------------
// Theme
// ---------------------------------------------------------------------------

static const UiTheme DEFAULT_THEME = {
    .panel_bg           = {0.16f, 0.17f, 0.20f, 1.0f},
    .panel_header       = {0.10f, 0.11f, 0.14f, 1.0f},
    .panel_border       = {0.30f, 0.30f, 0.35f, 1.0f},
    .title_text         = {0.80f, 0.80f, 0.80f, 1.0f},
    .text               = {1.00f, 1.00f, 1.00f, 1.0f},
    .text_muted         = {0.55f, 0.55f, 0.60f, 1.0f},
    .button             = {0.30f, 0.40f, 0.60f, 1.0f},
    .button_text        = {1.00f, 1.00f, 1.00f, 1.0f},
    .border             = {0.40f, 0.40f, 0.40f, 1.0f},
    .slider_bg          = {0.10f, 0.10f, 0.10f, 1.0f},
    .slider_fill        = {0.50f, 0.50f, 0.90f, 1.0f},
    .slider_fill_active = {0.80f, 0.80f, 0.90f, 1.0f},
    .input_bg           = {0.08f, 0.08f, 0.10f, 1.0f},
    .accent             = {0.35f, 0.60f, 1.00f, 1.0f},
    .header_height      = 30.0f,
    .padding            = 8.0f,
    .spacing            = 6.0f,
    .item_height        = 28.0f,
    .corner_radius      = 0.0f,
};

static UiTheme g_theme = DEFAULT_THEME;

UiTheme* ui_theme(void) { return &g_theme; }
void ui_theme_reset(void) { g_theme = DEFAULT_THEME; }

// ---------------------------------------------------------------------------
// Internal state
// ---------------------------------------------------------------------------

static Font* g_ui_font = NULL;

static double g_mouse_x = 0;
static double g_mouse_y = 0;
static int    g_mouse_down = 0;
static int    g_mouse_pressed = 0;   // went down this frame

// Widget identity: FNV-1a hash of the string id
static unsigned int g_active_id = 0;   // pressed on (mouse held)
static unsigned int g_hot_id = 0;      // hovered this frame

// Keyboard focus
#define UI_MAX_FOCUSABLE 128
#define UI_ID_MAX 64
typedef struct { unsigned int hash; char name[UI_ID_MAX]; int is_text; } FocusEntry;
static FocusEntry g_focus_list[2][UI_MAX_FOCUSABLE];  // [frame parity]
static int g_focus_count[2];
static int g_frame = 0;
static unsigned int g_focus_id = 0;
static char g_focus_name[UI_ID_MAX] = "";
static int g_focus_is_text = 0;
static int g_focus_seen = 0;         // focused widget drawn this frame

// Keys this frame (edges from window.poll_events)
static int g_key_enter, g_key_space, g_key_left, g_key_right, g_key_backspace;
static int g_key_escape, g_key_paste;
static const char* g_typed = "";

// Layout stack
typedef struct {
    float x, y, w;
    UiDirection dir;
    float spacing, item_h, item_w;
    int columns;
    float cursor;      // advance along the main axis
    float extent;      // max size on the cross axis
    int nested;
} UiLayout;
#define UI_MAX_LAYOUTS 16
static UiLayout g_layouts[UI_MAX_LAYOUTS];
static int g_layout_depth = 0;

static int g_initialized = 0;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

static unsigned int hash_id(const char* str) {
    unsigned int hash = 2166136261u;
    while (*str) {
        hash ^= (unsigned char)*str++;
        hash *= 16777619u;
    }
    return hash ? hash : 1u;  // 0 means "none"
}

static int point_in_rect(double px, double py, float rx, float ry, float rw, float rh) {
    return (px >= rx && px <= rx + rw && py >= ry && py <= ry + rh);
}

static float clampf(float v, float lo, float hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

static Color scaled(Color c, float mult) {
    return (Color){clampf(c.r * mult, 0, 1), clampf(c.g * mult, 0, 1), clampf(c.b * mult, 0, 1), c.a};
}

static void fill_box(float x, float y, float w, float h, Color c) {
    if (g_theme.corner_radius > 0.0f) render_rect_rounded_filled(x, y, w, h, g_theme.corner_radius, c);
    else render_rect_filled(x, y, w, h, c);
}

static void stroke_box(float x, float y, float w, float h, Color c) {
    if (g_theme.corner_radius > 0.0f) render_rect_rounded(x, y, w, h, g_theme.corner_radius, c);
    else render_rect(x, y, w, h, c);
}

static void focus_outline(float x, float y, float w, float h) {
    float old = render_get_line_width();
    render_set_line_width(2.0f);
    stroke_box(x - 2, y - 2, w + 4, h + 4, g_theme.accent);
    render_set_line_width(old);
}

static void draw_text(const char* text, float x, float y, Color c) {
    if (!g_ui_font || !text) return;
    // Primitives drawn so far must sit behind the text, and later ones on top
    renderer_flush();
    render_text(g_ui_font, text, x, y, c);
    text_renderer_flush();
}

static float text_width(const char* text) {
    if (!g_ui_font || !text) return 0.0f;
    float w = 0, h = 0;
    text_measure(g_ui_font, text, &w, &h);
    return w;
}

// y that vertically centers one line of text in a box of height h
static float text_y_centered(float y, float h) {
    if (!g_ui_font) return y;
    return y + (h - g_ui_font->line_height) * 0.5f;
}

static int key_flags(Window* win, int key) {
    return win ? input_state_key_flags(&win->input, key) : 0;
}

static int key_hit(Window* win, int key) {  // pressed or OS repeat
    return (key_flags(win, key) & (INPUT_PRESSED | INPUT_REPEATED)) != 0;
}

static int key_down(Window* win, int key) {
    return (key_flags(win, key) & INPUT_DOWN) != 0;
}

// Registers a focusable widget for this frame; returns 1 if it has focus
static int focusable(unsigned int wid, const char* id, int is_text) {
    int slot = g_frame & 1;
    if (g_focus_count[slot] < UI_MAX_FOCUSABLE) {
        FocusEntry* e = &g_focus_list[slot][g_focus_count[slot]++];
        e->hash = wid;
        e->is_text = is_text;
        snprintf(e->name, sizeof(e->name), "%s", id);
    }
    if (g_focus_id == wid) {
        g_focus_seen = 1;
        g_focus_is_text = is_text;
        return 1;
    }
    return 0;
}

static void focus_set(unsigned int wid, const char* name, int is_text) {
    g_focus_id = wid;
    g_focus_seen = wid != 0;  // focused from a widget being drawn right now
    g_focus_is_text = wid ? is_text : 0;
    snprintf(g_focus_name, sizeof(g_focus_name), "%s", wid && name ? name : "");
}

// Mouse interaction shared by all widgets. Returns 1 while hovered.
static int interact(unsigned int wid, const char* id, int is_text, float x, float y, float w, float h) {
    int hover = point_in_rect(g_mouse_x, g_mouse_y, x, y, w, h);
    if (hover) {
        g_hot_id = wid;
        if (g_mouse_pressed) {
            g_active_id = wid;
            focus_set(wid, id, is_text);
        }
    }
    return hover;
}

// ---------------------------------------------------------------------------
// Lifecycle
// ---------------------------------------------------------------------------

void ui_init(void) {
    // NOTE: do NOT reset g_ui_font here — set_font may be called before the
    // first begin_frame, and ui_init is invoked lazily from begin_frame.
    g_active_id = 0;
    g_hot_id = 0;
    g_mouse_x = 0;
    g_mouse_y = 0;
    g_mouse_down = 0;
    g_mouse_pressed = 0;
    g_focus_count[0] = g_focus_count[1] = 0;
    focus_set(0, NULL, 0);
    g_layout_depth = 0;
    g_initialized = 1;
}

void ui_shutdown(void) {
    g_ui_font = NULL;
    g_initialized = 0;
}

void ui_set_font(Font* font) {
    g_ui_font = font;
}

void ui_font_destroyed(Font* font) {
    if (g_ui_font == font) {
        g_ui_font = NULL;
    }
}

void ui_begin_frame(void) {
    if (!g_initialized) ui_init();

    Window* win = pudim_get_active_window();
    if (win && win->handle) {
        window_get_mouse_position(win, &g_mouse_x, &g_mouse_y);
        int flags = input_state_mouse_flags(&win->input, GLFW_MOUSE_BUTTON_LEFT);
        g_mouse_down = (flags & INPUT_DOWN) != 0;
        g_mouse_pressed = (flags & INPUT_PRESSED) != 0;
    } else {
        g_mouse_x = g_mouse_y = 0;
        g_mouse_down = g_mouse_pressed = 0;
    }

    g_key_enter = key_hit(win, GLFW_KEY_ENTER) || key_hit(win, GLFW_KEY_KP_ENTER);
    g_key_space = key_hit(win, GLFW_KEY_SPACE);
    g_key_left = key_hit(win, GLFW_KEY_LEFT);
    g_key_right = key_hit(win, GLFW_KEY_RIGHT);
    g_key_backspace = key_hit(win, GLFW_KEY_BACKSPACE);
    g_key_escape = (key_flags(win, GLFW_KEY_ESCAPE) & INPUT_PRESSED) != 0;
    int ctrl = key_down(win, GLFW_KEY_LEFT_CONTROL) || key_down(win, GLFW_KEY_RIGHT_CONTROL) ||
               key_down(win, GLFW_KEY_LEFT_SUPER) || key_down(win, GLFW_KEY_RIGHT_SUPER);
    g_key_paste = ctrl && (key_flags(win, GLFW_KEY_V) & INPUT_PRESSED);
    g_typed = (win && !ctrl) ? win->input.text : "";

    // Tab / Shift+Tab walk the widgets registered last frame
    int prev = g_frame & 1;
    if (key_hit(win, GLFW_KEY_TAB) && g_focus_count[prev] > 0) {
        int n = g_focus_count[prev];
        int back = key_down(win, GLFW_KEY_LEFT_SHIFT) || key_down(win, GLFW_KEY_RIGHT_SHIFT);
        int idx = -1;
        for (int i = 0; i < n; i++) {
            if (g_focus_list[prev][i].hash == g_focus_id) { idx = i; break; }
        }
        if (idx < 0) idx = back ? n - 1 : 0;
        else idx = back ? (idx + n - 1) % n : (idx + 1) % n;
        FocusEntry* e = &g_focus_list[prev][idx];
        focus_set(e->hash, e->name, e->is_text);
    }
    if (g_key_escape) focus_set(0, NULL, 0);

    g_frame++;
    g_focus_count[g_frame & 1] = 0;
    g_focus_seen = 0;
    g_hot_id = 0;
    g_layout_depth = 0;
}

void ui_end_frame(void) {
    // Clicking outside every widget drops the keyboard focus
    if (g_mouse_pressed && g_hot_id == 0) focus_set(0, NULL, 0);
    // A focused widget that was not drawn this frame no longer exists
    if (g_focus_id && !g_focus_seen) focus_set(0, NULL, 0);

    if (!g_mouse_down) {
        g_active_id = 0;
    }
    g_layout_depth = 0;

    // Flush all pending draws so the UI layer is fully committed
    renderer_flush();
    text_renderer_flush();
}

// ---------------------------------------------------------------------------
// Focus API
// ---------------------------------------------------------------------------

const char* ui_get_focus(void) {
    return g_focus_id ? g_focus_name : NULL;
}

void ui_set_focus(const char* id) {
    if (!id) {
        focus_set(0, NULL, 0);
        return;
    }
    // Whether it is a text input is known once the widget is drawn
    focus_set(hash_id(id), id, 0);
    g_focus_seen = 1;
}

int ui_wants_keyboard(void) {
    return g_focus_id != 0 && g_focus_is_text;
}

// ---------------------------------------------------------------------------
// Layout
// ---------------------------------------------------------------------------

static float row_item_width(const UiLayout* l) {
    if (l->item_w > 0.0f) return l->item_w;
    if (l->columns > 0) return (l->w - l->spacing * (float)(l->columns - 1)) / (float)l->columns;
    return 100.0f;
}

int ui_layout_active(void) {
    return g_layout_depth > 0;
}

int ui_layout_next(float req_w, float req_h, float* x, float* y, float* w, float* h) {
    if (g_layout_depth == 0) return 0;
    UiLayout* l = &g_layouts[g_layout_depth - 1];
    float iw, ih = req_h > 0.0f ? req_h : l->item_h;
    if (l->dir == UI_COLUMN) {
        iw = req_w > 0.0f ? req_w : l->w;
        *x = l->x;
        *y = l->y + l->cursor;
        l->cursor += ih + l->spacing;
        if (iw > l->extent) l->extent = iw;
    } else {
        iw = req_w > 0.0f ? req_w : row_item_width(l);
        *x = l->x + l->cursor;
        *y = l->y;
        l->cursor += iw + l->spacing;
        if (ih > l->extent) l->extent = ih;
    }
    *w = iw;
    *h = ih;
    return 1;
}

int ui_layout_begin(float x, float y, float w, UiDirection dir,
                    float spacing, float item_height, float item_width, int columns) {
    if (g_layout_depth >= UI_MAX_LAYOUTS) return 0;
    int nested = 0;
    if (isnan(x) || isnan(y)) {
        if (g_layout_depth == 0) return 0;
        UiLayout* parent = &g_layouts[g_layout_depth - 1];
        nested = 1;
        if (parent->dir == UI_COLUMN) {
            x = parent->x;
            y = parent->y + parent->cursor;
            if (isnan(w)) w = parent->w;
        } else {
            x = parent->x + parent->cursor;
            y = parent->y;
            if (isnan(w)) w = row_item_width(parent);
        }
    }
    if (isnan(w)) w = 200.0f;
    // Nested layouts inherit the spacing and item height they do not set
    if (nested) {
        const UiLayout* parent = &g_layouts[g_layout_depth - 1];
        if (spacing < 0.0f) spacing = parent->spacing;
        if (item_height <= 0.0f) item_height = parent->item_h;
    }
    UiLayout* l = &g_layouts[g_layout_depth++];
    l->x = x;
    l->y = y;
    l->w = w;
    l->dir = dir;
    l->spacing = spacing >= 0.0f ? spacing : g_theme.spacing;
    l->item_h = item_height > 0.0f ? item_height : g_theme.item_height;
    l->item_w = item_width;
    l->columns = columns;
    l->cursor = 0.0f;
    l->extent = 0.0f;
    l->nested = nested;
    return 1;
}

int ui_layout_end(float* used_w, float* used_h) {
    if (g_layout_depth == 0) return 0;
    UiLayout* l = &g_layouts[--g_layout_depth];
    float main = l->cursor > 0.0f ? l->cursor - l->spacing : 0.0f;
    float uw, uh;
    if (l->dir == UI_COLUMN) { uw = l->w; uh = main; }
    else { uw = main; uh = l->extent; }
    if (used_w) *used_w = uw;
    if (used_h) *used_h = uh;

    if (l->nested && g_layout_depth > 0) {
        UiLayout* parent = &g_layouts[g_layout_depth - 1];
        if (parent->dir == UI_COLUMN) {
            parent->cursor += uh + parent->spacing;
            if (uw > parent->extent) parent->extent = uw;
        } else {
            parent->cursor += uw + parent->spacing;
            if (uh > parent->extent) parent->extent = uh;
        }
    }
    return 1;
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

void ui_label(const char* text, float x, float y, float r, float g, float b, float a) {
    draw_text(text, x, y, (Color){r, g, b, a});
}

void ui_label_in_box(const char* text, float x, float y, float h, Color c) {
    draw_text(text, x, text_y_centered(y, h), c);
}

void ui_panel(const char* title, float x, float y, float w, float h) {
    fill_box(x, y, w, h, g_theme.panel_bg);
    if (g_theme.header_height > 0.0f) {
        fill_box(x, y, w, g_theme.header_height, g_theme.panel_header);
    }
    stroke_box(x, y, w, h, g_theme.panel_border);

    if (title) {
        float hh = g_theme.header_height > 0.0f ? g_theme.header_height : g_theme.item_height;
        draw_text(title, x + 10, text_y_centered(y, hh), g_theme.title_text);
    }
}

int ui_button(const char* id, const char* label, float x, float y, float w, float h, float r, float g, float b) {
    unsigned int wid = hash_id(id);
    int focused = focusable(wid, id, 0);
    interact(wid, id, 0, x, y, w, h);

    float mult = 1.0f;
    if (g_hot_id == wid) mult = (g_active_id == wid) ? 0.7f : 1.3f;

    fill_box(x, y, w, h, scaled((Color){r, g, b, 1.0f}, mult));
    stroke_box(x, y, w, h, g_theme.border);
    if (focused) focus_outline(x, y, w, h);

    if (label && *label) {
        float tx = x + (w - text_width(label)) * 0.5f;
        draw_text(label, tx, text_y_centered(y, h), g_theme.button_text);
    }

    // Click fires on release over the widget it was pressed on
    if (!g_mouse_down && g_hot_id == wid && g_active_id == wid) return 1;
    if (focused && (g_key_enter || g_key_space)) return 1;
    return 0;
}

float ui_slider_ex(const char* id, const char* label, float x, float y, float w, float h,
                   float value, float min_val, float max_val, float step) {
    unsigned int wid = hash_id(id);
    int focused = focusable(wid, id, 0);
    interact(wid, id, 0, x, y, w, h);

    float range = max_val - min_val;
    if (g_active_id == wid && w > 0.0f) {
        float percent = clampf((float)(g_mouse_x - (double)x) / w, 0.0f, 1.0f);
        value = min_val + percent * range;
    }
    if (focused && (g_key_left || g_key_right)) {
        if (step <= 0.0f) step = range * 0.05f;
        value += g_key_right ? step : -step;
        value = min_val < max_val ? clampf(value, min_val, max_val) : clampf(value, max_val, min_val);
    }

    fill_box(x, y, w, h, g_theme.slider_bg);
    float t = range != 0.0f ? clampf((value - min_val) / range, 0.0f, 1.0f) : 0.0f;
    if (t > 0.0f) {
        render_rect_filled(x, y, t * w, h, g_active_id == wid ? g_theme.slider_fill_active : g_theme.slider_fill);
    }
    stroke_box(x, y, w, h, g_theme.panel_border);
    if (focused) focus_outline(x, y, w, h);

    if (label) {
        char buf[160];
        snprintf(buf, sizeof(buf), "%s: %.2f", label, value);
        draw_text(buf, x + g_theme.padding, text_y_centered(y, h), g_theme.text);
    }
    return value;
}

float ui_slider(const char* id, const char* label, float x, float y, float w, float h, float value, float min_val, float max_val) {
    return ui_slider_ex(id, label, x, y, w, h, value, min_val, max_val, 0.0f);
}

float ui_checkbox_width(const char* label, float h) {
    float tw = (label && *label) ? text_width(label) : 0.0f;
    float box = h > 22.0f ? h * 0.72f : h;
    return box + (tw > 0.0f ? g_theme.padding + tw : 0.0f);
}

int ui_checkbox(const char* id, const char* label, float x, float y, float w, float h, int checked) {
    unsigned int wid = hash_id(id);
    int focused = focusable(wid, id, 0);
    interact(wid, id, 0, x, y, w, h);

    // Tall slots (layouts) get a smaller box, vertically centered
    float box = h > 22.0f ? h * 0.72f : h;
    float by = y + (h - box) * 0.5f;
    float mult = g_hot_id == wid ? 1.3f : 1.0f;
    fill_box(x, by, box, box, scaled(g_theme.input_bg, mult));
    stroke_box(x, by, box, box, g_hot_id == wid ? g_theme.accent : g_theme.border);
    if (focused) focus_outline(x, by, box, box);

    int toggled = (!g_mouse_down && g_hot_id == wid && g_active_id == wid) ||
                  (focused && (g_key_enter || g_key_space));
    if (toggled) checked = !checked;

    if (checked) {
        float inset = box * 0.22f;
        fill_box(x + inset, by + inset, box - 2 * inset, box - 2 * inset, g_theme.accent);
    }
    if (label && *label) {
        draw_text(label, x + box + g_theme.padding, text_y_centered(y, h), g_theme.text);
    }
    return checked;
}

// Bytes of the last UTF-8 character of s[0..len)
static size_t utf8_last_char_len(const char* s, size_t len) {
    if (len == 0) return 0;
    size_t i = len - 1;
    while (i > 0 && ((unsigned char)s[i] & 0xC0) == 0x80) i--;
    return len - i;
}

// Append src to dst (within limit bytes) without splitting a UTF-8 character
static size_t append_utf8(char* dst, size_t len, size_t limit, const char* src, int single_line) {
    for (const unsigned char* p = (const unsigned char*)src; *p;) {
        size_t n = 1;
        if (*p >= 0xF0) n = 4;
        else if (*p >= 0xE0) n = 3;
        else if (*p >= 0xC0) n = 2;
        if (single_line && (*p == '\n' || *p == '\r' || *p == '\t')) { p++; continue; }
        if (len + n > limit) break;
        size_t k;
        for (k = 0; k < n && p[k]; k++) dst[len + k] = (char)p[k];
        if (k < n) break;  // truncated sequence at the end of src
        len += n;
        p += n;
    }
    dst[len] = '\0';
    return len;
}

int ui_text_input(const char* id, const char* text, float x, float y, float w, float h,
                  const char* placeholder, int max_bytes,
                  char* out, size_t out_size, int* submitted) {
    if (submitted) *submitted = 0;
    if (!out || out_size == 0) return 0;
    unsigned int wid = hash_id(id);
    int focused = focusable(wid, id, 1);
    interact(wid, id, 1, x, y, w, h);
    if (!focused && g_focus_id == wid) focused = 1;  // just clicked

    size_t limit = out_size - 1;
    if (max_bytes > 0 && (size_t)max_bytes < limit) limit = (size_t)max_bytes;
    size_t len = 0;
    out[0] = '\0';
    len = append_utf8(out, 0, limit, text ? text : "", 0);
    int changed = 0;

    if (focused) {
        if (g_key_backspace && len > 0) {
            len -= utf8_last_char_len(out, len);
            out[len] = '\0';
            changed = 1;
        }
        if (*g_typed) {
            size_t before = len;
            len = append_utf8(out, len, limit, g_typed, 1);
            changed |= len != before;
        }
        if (g_key_paste) {
            Window* win = pudim_get_active_window();
            const char* clip = (win && win->handle) ? glfwGetClipboardString(win->handle) : NULL;
            if (clip) {
                size_t before = len;
                len = append_utf8(out, len, limit, clip, 1);
                changed |= len != before;
            }
        }
        if (g_key_enter && submitted) *submitted = 1;
    }

    fill_box(x, y, w, h, g_theme.input_bg);
    stroke_box(x, y, w, h, focused ? g_theme.accent : g_theme.border);

    float pad = g_theme.padding;
    float ty = text_y_centered(y, h);
    if (len == 0 && !focused && placeholder) {
        draw_text(placeholder, x + pad, ty, g_theme.text_muted);
    } else {
        // Show the end of the text when it is wider than the box
        const char* shown = out;
        float avail = w - 2 * pad;
        while (*shown && text_width(shown) > avail) {
            shown++;
            while (((unsigned char)*shown & 0xC0) == 0x80) shown++;
        }
        draw_text(shown, x + pad, ty, g_theme.text);
        if (focused && fmod(glfwGetTime(), 1.0) < 0.6) {
            float cx = x + pad + text_width(shown) + 1.0f;
            float ch = g_ui_font ? g_ui_font->line_height : h - 2 * pad;
            render_rect_filled(cx, ty, 2.0f, ch, g_theme.accent);
        }
    }
    return changed;
}
