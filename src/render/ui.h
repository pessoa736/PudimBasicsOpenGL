#ifndef UI_H
#define UI_H

#include <stddef.h>
#include "text.h"
#include "renderer.h"

// ── Theme ────────────────────────────────────────────────────────────────────

typedef struct {
    Color panel_bg, panel_header, panel_border, title_text;
    Color text, text_muted;                    // labels / placeholders
    Color button, button_text, border;
    Color slider_bg, slider_fill, slider_fill_active;
    Color input_bg;
    Color accent;                              // focus outline, check mark, caret
    float header_height;                       // panel title bar
    float padding;                             // inner padding of widgets
    float spacing;                             // gap between layout items
    float item_height;                         // default widget height in layouts
    float corner_radius;                       // 0 = square corners
} UiTheme;

UiTheme* ui_theme(void);         // the live theme (edit in place)
void ui_theme_reset(void);       // back to the default look

// ── Frame ────────────────────────────────────────────────────────────────────

// Initialize UI system (called lazily on first begin_frame)
void ui_init(void);

// Shutdown UI system
void ui_shutdown(void);

// Set the font used by all UI widgets (NULL = no text)
void ui_set_font(Font* font);

// Called by font_destroy: stops the UI from using a freed font
void ui_font_destroyed(Font* font);

// Begin a new UI frame: reads mouse/keyboard from the current window
// (edges come from window.poll_events, so poll once per frame)
void ui_begin_frame(void);

// End the current UI frame: flushes all pending draws
void ui_end_frame(void);

// ── Layout ───────────────────────────────────────────────────────────────────
// Widgets given no position take the next slot of the innermost layout.

typedef enum { UI_COLUMN = 0, UI_ROW = 1 } UiDirection;

// Start a layout at (x, y) with width w. Pass NAN for x/y/w to nest it in the
// current layout's next slot. item_w = 0 / columns = 0 mean automatic.
// Returns 0 if the layout stack is full.
int ui_layout_begin(float x, float y, float w, UiDirection dir,
                    float spacing, float item_height, float item_width, int columns);
// Ends the innermost layout; returns its used width/height. 0 if none open.
int ui_layout_end(float* used_w, float* used_h);
int ui_layout_active(void);
// Next slot (req_w/req_h <= 0 = layout default). Returns 0 without a layout.
int ui_layout_next(float req_w, float req_h, float* x, float* y, float* w, float* h);

// ── Focus ────────────────────────────────────────────────────────────────────

const char* ui_get_focus(void);              // focused widget id or NULL
void ui_set_focus(const char* id);           // NULL clears
int  ui_wants_keyboard(void);                // a text input has focus

// ── Widgets ──────────────────────────────────────────────────────────────────

// Draw a text label at (x, y) with the given color
void ui_label(const char* text, float x, float y, float r, float g, float b, float a);

// Label vertically centered in a box of height h starting at y
void ui_label_in_box(const char* text, float x, float y, float h, Color c);

// Draw a panel with optional title bar at (x, y, w, h)
void ui_panel(const char* title, float x, float y, float w, float h);

// Draw an interactive button. Returns 1 if clicked (or activated with
// Enter/Space while focused) this frame.
int ui_button(const char* id, const char* label, float x, float y, float w, float h, float r, float g, float b);

// Draw an interactive slider. Returns the (possibly updated) value.
// While focused, Left/Right move it by `step` (<= 0: 5% of the range).
float ui_slider_ex(const char* id, const char* label, float x, float y, float w, float h,
                   float value, float min_val, float max_val, float step);
float ui_slider(const char* id, const char* label, float x, float y, float w, float h, float value, float min_val, float max_val);

// Checkbox: square box of size h at (x, y), label on its right; the whole
// w x h area is clickable. Returns the new checked state.
int ui_checkbox(const char* id, const char* label, float x, float y, float w, float h, int checked);

// Single-line text input. Writes the (possibly edited) text to out and
// returns 1 if it changed this frame. *submitted = 1 when Enter was pressed.
// max_bytes limits the UTF-8 length (<= 0: out_size - 1).
int ui_text_input(const char* id, const char* text, float x, float y, float w, float h,
                  const char* placeholder, int max_bytes,
                  char* out, size_t out_size, int* submitted);

// Width a checkbox with this label needs at height h
float ui_checkbox_width(const char* label, float h);

#endif // UI_H
