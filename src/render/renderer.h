#ifndef RENDERER_H
#define RENDERER_H

#include <glad/glad.h>
#include <stdbool.h>

// Color structure
typedef struct {
    float r, g, b, a;
} Color;

// Predefined colors
#define COLOR_WHITE   (Color){1.0f, 1.0f, 1.0f, 1.0f}
#define COLOR_BLACK   (Color){0.0f, 0.0f, 0.0f, 1.0f}
#define COLOR_RED     (Color){1.0f, 0.0f, 0.0f, 1.0f}
#define COLOR_GREEN   (Color){0.0f, 1.0f, 0.0f, 1.0f}
#define COLOR_BLUE    (Color){0.0f, 0.0f, 1.0f, 1.0f}
#define COLOR_YELLOW  (Color){1.0f, 1.0f, 0.0f, 1.0f}
#define COLOR_CYAN    (Color){0.0f, 1.0f, 1.0f, 1.0f}
#define COLOR_MAGENTA (Color){1.0f, 0.0f, 1.0f, 1.0f}
#define COLOR_ORANGE  (Color){1.0f, 0.5f, 0.0f, 1.0f}
#define COLOR_PURPLE  (Color){0.5f, 0.0f, 0.5f, 1.0f}

// Color helpers
Color color_rgb(int r, int g, int b);
Color color_rgba(int r, int g, int b, int a);
Color color_hex(unsigned int hex);

// Core renderer functions
// renderer_init creates the GL objects of all built-in renderers for the
// current context. Returns 0 on failure (see renderer_get_error). Calling it
// is optional: everything is also created lazily on first use.
int renderer_init(void);
const char* renderer_get_error(void);
void renderer_shutdown(void);
void renderer_clear(float r, float g, float b, float a);
void renderer_set_viewport(int x, int y, int width, int height);

// 2D Drawing functions
void renderer_begin(int screen_width, int screen_height);
void renderer_end(void);
void renderer_flush(void);

// Primitive drawing (coordinates in pixels, sub-pixel precision)
void render_pixel(float x, float y, Color color);
void render_line(float x1, float y1, float x2, float y2, Color color);
void render_rect(float x, float y, float width, float height, Color color);
void render_rect_filled(float x, float y, float width, float height, Color color);
void render_circle(float cx, float cy, float radius, Color color);
void render_circle_filled(float cx, float cy, float radius, Color color);
void render_triangle(float x1, float y1, float x2, float y2, float x3, float y3, Color color);
void render_triangle_filled(float x1, float y1, float x2, float y2, float x3, float y3, Color color);

// Polylines and polygons: pts = {x1, y1, x2, y2, ...}, n points
void render_polyline(const float* pts, int n, int closed, Color color);
void render_polygon_filled(const float* pts, int n, Color color);  // ear clipping (concave ok)

// Arcs (degrees; 0 = +x, increasing clockwise on screen) and rounded rects
void render_arc(float cx, float cy, float radius, float start_deg, float end_deg, Color color);
void render_arc_filled(float cx, float cy, float radius, float start_deg, float end_deg, Color color);
void render_rect_rounded(float x, float y, float w, float h, float radius, Color color);
void render_rect_rounded_filled(float x, float y, float w, float h, float radius, Color color);

// Point size / line width (>= 1). Widths above 1 are drawn as triangles,
// since wide GL lines are not available in the core profile.
void render_set_point_size(float size);
void render_set_line_width(float width);
float render_get_point_size(void);
float render_get_line_width(void);

// ── Render targets ──────────────────────────────────────────────────────────
struct Texture;

// Draw into a texture created with texture_create_target (NULL = back to the
// window). Flushes pending draws, binds the framebuffer and sets the viewport
// and projection to the texture size. Returns 0 if the texture is not a
// usable target.
int renderer_set_target(struct Texture* target);
struct Texture* renderer_get_target(void);

// Projection used by all batches: camera or UI ortho, Y-flipped when drawing
// into a render target (so targets store row 0 at the top)
void renderer_compute_projection(float* out, int width, int height);

// ── Blending ────────────────────────────────────────────────────────────────
typedef enum {
    BLEND_ALPHA = 0,       // normal transparency (default)
    BLEND_ADD,             // additive: glow, light, particles
    BLEND_MULTIPLY,        // darken: shadows, tinting
    BLEND_PREMULTIPLIED,   // colors already multiplied by alpha
    BLEND_NONE,            // overwrite, alpha ignored
} BlendMode;

// Flushes pending draws when the mode changes
void renderer_set_blend_mode(BlendMode mode);
BlendMode renderer_get_blend_mode(void);
// Applies the current mode to GL state (called by every batch flush)
void renderer_apply_blend(void);

// UI rendering (screen-space, ignores camera)
void renderer_begin_ui(int screen_width, int screen_height);
void renderer_end_ui(void);

// Shared rendering state — queried by text/texture renderers
int renderer_is_ui_mode(void);
void renderer_get_ui_projection(float* out, int screen_width, int screen_height);

// Active batch tracking — ensures correct draw order across renderers
typedef enum {
    BATCH_NONE = 0,
    BATCH_PRIMITIVES,
    BATCH_TEXTURES,
    BATCH_TEXT
} ActiveBatchType;

// Call before adding geometry to a batch. Automatically flushes the previous
// batch if a different renderer was active, preserving painter's-algorithm order.
void renderer_switch_batch(ActiveBatchType new_batch);

// Gradient rectangle
void render_rect_gradient(float x, float y, float width, float height, Color top_color, Color bottom_color);

// Read a pixel from the framebuffer (for testing / color picking)
// Returns RGBA values in the range 0-255. Coordinates are screen-space.
void renderer_read_pixel(int x, int y, int screen_height, unsigned char* r, unsigned char* g, unsigned char* b, unsigned char* a);

#endif // RENDERER_H
