#include "renderer.h"
#include "texture.h"
#include "text.h"
#include "camera.h"
#include "gl_context.h"
#include "shader.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

// External functions from texture.c / text.c
extern void texture_renderer_set_screen_size(int width, int height);
extern void text_renderer_set_screen_size(int width, int height);

// Shader sources
static const char vertex_shader_src[] =
    "#version 330 core\n"
    "layout (location = 0) in vec2 aPos;\n"
    "layout (location = 1) in vec4 aColor;\n"
    "out vec4 vertexColor;\n"
    "uniform mat4 projection;\n"
    "uniform float pointSize;\n"
    "void main() {\n"
    "    gl_Position = projection * vec4(aPos, 0.0, 1.0);\n"
    "    gl_PointSize = pointSize;\n"
    "    vertexColor = aColor;\n"
    "}\n";

static const char fragment_shader_src[] =
    "#version 330 core\n"
    "in vec4 vertexColor;\n"
    "out vec4 FragColor;\n"
    "void main() {\n"
    "    FragColor = vertexColor;\n"
    "}\n";

// Batch rendering
#define MAX_VERTICES 65536
#define VERTEX_SIZE 6  // x, y, r, g, b, a

// Default GL state for a fresh context (runs once per context)
static void primitives_on_create(void) {
    glDisable(GL_DEPTH_TEST);
    glDepthMask(GL_FALSE);  // Don't write to depth buffer (2D engine)
    glEnable(GL_BLEND);
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
    glEnable(GL_PROGRAM_POINT_SIZE);
}

static GlPipeline g_pipeline = {
    .name = "Renderer",
    .vertex_src = vertex_shader_src,
    .fragment_src = fragment_shader_src,
    .texture_uniform = NULL,
    .attrib_sizes = {2, 4, 0, 0},
    .stride_floats = VERTEX_SIZE,
    .buffer_bytes = MAX_VERTICES * VERTEX_SIZE * sizeof(float),
    .on_create = primitives_on_create,
};

typedef struct {
    float vertices[MAX_VERTICES * VERTEX_SIZE];
    int vertex_count;
    GLenum current_mode;

    int screen_width;
    int screen_height;
    float projection[16];

    float point_size;
    float line_width;
} RendererState;

static RendererState state = {
    .vertex_count = 0,
    .current_mode = GL_TRIANGLES,
    .point_size = 1.0f,
    .line_width = 1.0f,
};

// Render target (NULL = window) and the window state to restore afterwards
static Texture* g_target = NULL;
static unsigned int g_target_context = 0;
static int g_saved_viewport[4];
static int g_saved_width, g_saved_height;

static BlendMode g_blend_mode = BLEND_ALPHA;

// Active batch tracking for draw-order preservation across renderers
static ActiveBatchType g_active_batch = BATCH_NONE;

static char g_last_error[1024] = "";

static void identity(float* m) {
    memset(m, 0, 16 * sizeof(float));
    m[0] = m[5] = m[10] = m[15] = 1.0f;
}

static int target_active(void) {
    return g_target && g_target_context == gl_ctx_current_context();
}

static void flush_all(void);

// Color helpers
Color color_rgb(int r, int g, int b) {
    return (Color){r / 255.0f, g / 255.0f, b / 255.0f, 1.0f};
}

Color color_rgba(int r, int g, int b, int a) {
    return (Color){r / 255.0f, g / 255.0f, b / 255.0f, a / 255.0f};
}

Color color_hex(unsigned int hex) {
    return (Color){
        ((hex >> 16) & 0xFF) / 255.0f,
        ((hex >> 8) & 0xFF) / 255.0f,
        (hex & 0xFF) / 255.0f,
        1.0f
    };
}

// --- Lifecycle ---

int renderer_init(void) {
    g_last_error[0] = '\0';

    if (!gl_pipeline_acquire(&g_pipeline)) {
        snprintf(g_last_error, sizeof(g_last_error), "%s", g_pipeline.error);
        return 0;
    }
    if (!texture_renderer_init()) {
        snprintf(g_last_error, sizeof(g_last_error), "%s", texture_renderer_get_error());
        return 0;
    }
    if (!text_renderer_init()) {
        snprintf(g_last_error, sizeof(g_last_error), "%s", text_renderer_get_error());
        return 0;
    }
    return 1;
}

const char* renderer_get_error(void) {
    return g_last_error;
}

void renderer_shutdown(void) {
    // Frees the GL objects owned by the current context (all pipelines)
    gl_ctx_release_context(gl_ctx_current_context());
}

void renderer_clear(float r, float g, float b, float a) {
    if (gl_ctx_current_context() == 0) return;
    glClearColor(r, g, b, a);
    glClear(GL_COLOR_BUFFER_BIT);
}

void renderer_set_viewport(int x, int y, int width, int height) {
    if (gl_ctx_current_context() == 0) return;
    glViewport(x, y, width, height);
}

void renderer_begin(int screen_width, int screen_height) {
    state.screen_width = screen_width;
    state.screen_height = screen_height;
    state.vertex_count = 0;
    g_active_batch = BATCH_NONE;

    texture_renderer_set_screen_size(screen_width, screen_height);
    text_renderer_set_screen_size(screen_width, screen_height);

    // Projection * view matrix (incorporates camera transform)
    renderer_compute_projection(state.projection, screen_width, screen_height);
}

void renderer_flush(void) {
    if (state.vertex_count == 0) return;

    GlPipelineSlot* slot = gl_pipeline_acquire(&g_pipeline);
    if (!slot) {
        // No context or broken pipeline: drop the batch instead of crashing
        state.vertex_count = 0;
        return;
    }

    if (state.screen_width <= 0 || state.screen_height <= 0) {
        identity(state.projection);
    }

    // A custom shader (shader:use()) replaces the built-in one
    GLuint program = slot->program;
    GLint loc_projection = slot->loc_projection;
    GLint loc_point_size = slot->loc_point_size;
    Shader* custom = shader_get_active();
    if (custom) {
        program = custom->program;
        loc_projection = glGetUniformLocation(program, "projection");
        loc_point_size = glGetUniformLocation(program, "pointSize");
    }

    renderer_apply_blend();
    glUseProgram(program);
    if (loc_projection >= 0) {
        glUniformMatrix4fv(loc_projection, 1, GL_FALSE, state.projection);
    }
    if (loc_point_size >= 0) {
        glUniform1f(loc_point_size, state.point_size);
    }

    glBindVertexArray(slot->vao);
    glBindBuffer(GL_ARRAY_BUFFER, slot->vbo);
    glBufferSubData(GL_ARRAY_BUFFER, 0, state.vertex_count * VERTEX_SIZE * sizeof(float), state.vertices);

    glDrawArrays(state.current_mode, 0, state.vertex_count);

    glBindBuffer(GL_ARRAY_BUFFER, 0);
    glBindVertexArray(0);

    state.vertex_count = 0;
}

void renderer_end(void) {
    renderer_flush();
    texture_renderer_flush();
    text_renderer_flush();
    g_active_batch = BATCH_NONE;
    if (gl_ctx_current_context() != 0) glUseProgram(0);
}

// Internal: add vertex to batch
static void add_vertex(float x, float y, Color color) {
    if (state.vertex_count >= MAX_VERTICES) {
        renderer_flush();
    }

    int idx = state.vertex_count * VERTEX_SIZE;
    state.vertices[idx + 0] = x;
    state.vertices[idx + 1] = y;
    state.vertices[idx + 2] = color.r;
    state.vertices[idx + 3] = color.g;
    state.vertices[idx + 4] = color.b;
    state.vertices[idx + 5] = color.a;
    state.vertex_count++;
}

static void set_mode(GLenum mode) {
    renderer_switch_batch(BATCH_PRIMITIVES);
    if (state.current_mode != mode) {
        renderer_flush();
        state.current_mode = mode;
    }
    // A primitive needs up to a few hundred vertices; never split a primitive
    // across a flush in GL_LINES / GL_TRIANGLES mode.
    if (state.vertex_count > MAX_VERTICES - 1024) {
        renderer_flush();
    }
}

static void add_quad(float x0, float y0, float x1, float y1,
                     float x2, float y2, float x3, float y3, Color c) {
    add_vertex(x0, y0, c);
    add_vertex(x1, y1, c);
    add_vertex(x2, y2, c);
    add_vertex(x0, y0, c);
    add_vertex(x2, y2, c);
    add_vertex(x3, y3, c);
}

static int is_thick(void) {
    return state.line_width > 1.0f;
}

// Thick segment as a quad. `cap` extends both ends by half the width (square
// caps), which closes the joints of polylines.
static void add_thick_segment(float x1, float y1, float x2, float y2, Color c, int cap) {
    float dx = x2 - x1;
    float dy = y2 - y1;
    float len = sqrtf(dx * dx + dy * dy);
    if (len <= 0.0f) return;

    float hw = state.line_width * 0.5f;
    float ux = dx / len, uy = dy / len;   // direction
    float nx = -uy * hw, ny = ux * hw;    // normal * half width

    if (cap) {
        x1 -= ux * hw; y1 -= uy * hw;
        x2 += ux * hw; y2 += uy * hw;
    }

    add_quad(x1 + nx, y1 + ny,
             x2 + nx, y2 + ny,
             x2 - nx, y2 - ny,
             x1 - nx, y1 - ny, c);
}

void render_set_point_size(float size) {
    if (size < 1.0f) size = 1.0f;
    if (size != state.point_size) {
        // Points already batched keep the size they were drawn with
        if (state.current_mode == GL_POINTS) renderer_flush();
        state.point_size = size;
    }
}

void render_set_line_width(float width) {
    if (width < 1.0f) width = 1.0f;
    state.line_width = width;
}

float render_get_line_width(void) {
    return state.line_width;
}

float render_get_point_size(void) {
    return state.point_size;
}

void render_pixel(float x, float y, Color color) {
    set_mode(GL_POINTS);
    add_vertex(floorf(x) + 0.5f, floorf(y) + 0.5f, color);
}

void render_line(float x1, float y1, float x2, float y2, Color color) {
    if (is_thick()) {
        set_mode(GL_TRIANGLES);
        add_thick_segment(x1, y1, x2, y2, color, 0);
        return;
    }
    set_mode(GL_LINES);
    add_vertex(x1, y1, color);
    add_vertex(x2, y2, color);
}

void render_rect(float x, float y, float width, float height, Color color) {
    if (is_thick()) {
        // Four non-overlapping strips centered on the rectangle's edges, so
        // translucent outlines blend evenly.
        set_mode(GL_TRIANGLES);
        float hw = state.line_width * 0.5f;
        float ox0 = x - hw, oy0 = y - hw;
        float ox1 = x + width + hw, oy1 = y + height + hw;
        float iy0 = y + hw, iy1 = y + height - hw;
        if (iy1 < iy0) iy1 = iy0;
        // Top and bottom (full outer width)
        add_quad(ox0, oy0, ox1, oy0, ox1, iy0, ox0, iy0, color);
        add_quad(ox0, iy1, ox1, iy1, ox1, oy1, ox0, oy1, color);
        // Left and right (between the strips)
        if (iy1 > iy0) {
            add_quad(ox0, iy0, x + hw, iy0, x + hw, iy1, ox0, iy1, color);
            add_quad(x + width - hw, iy0, ox1, iy0, ox1, iy1, x + width - hw, iy1, color);
        }
        return;
    }

    set_mode(GL_LINES);
    float x2 = x + width, y2 = y + height;
    add_vertex(x, y, color);   add_vertex(x2, y, color);    // Top
    add_vertex(x2, y, color);  add_vertex(x2, y2, color);   // Right
    add_vertex(x2, y2, color); add_vertex(x, y2, color);    // Bottom
    add_vertex(x, y2, color);  add_vertex(x, y, color);     // Left
}

void render_rect_filled(float x, float y, float width, float height, Color color) {
    set_mode(GL_TRIANGLES);
    add_quad(x, y, x + width, y, x + width, y + height, x, y + height, color);
}

static int circle_segments(float radius) {
    return radius < 10.0f ? 16 : (radius < 50.0f ? 32 : 64);
}

void render_circle(float cx, float cy, float radius, Color color) {
    float hw = is_thick() ? state.line_width * 0.5f : 0.0f;
    int segments = circle_segments(radius + hw);
    float angle_step = 2.0f * 3.14159265f / segments;

    if (is_thick()) {
        // Ring between radius - hw and radius + hw (no overlapping joints)
        set_mode(GL_TRIANGLES);
        float r_in = radius - hw;
        float r_out = radius + hw;
        if (r_in < 0.0f) r_in = 0.0f;
        for (int i = 0; i < segments; i++) {
            float c1 = cosf(i * angle_step), s1 = sinf(i * angle_step);
            float c2 = cosf((i + 1) * angle_step), s2 = sinf((i + 1) * angle_step);
            add_quad(cx + c1 * r_in,  cy + s1 * r_in,
                     cx + c1 * r_out, cy + s1 * r_out,
                     cx + c2 * r_out, cy + s2 * r_out,
                     cx + c2 * r_in,  cy + s2 * r_in, color);
        }
        return;
    }

    set_mode(GL_LINES);
    for (int i = 0; i < segments; i++) {
        float angle1 = i * angle_step;
        float angle2 = (i + 1) * angle_step;
        add_vertex(cx + cosf(angle1) * radius, cy + sinf(angle1) * radius, color);
        add_vertex(cx + cosf(angle2) * radius, cy + sinf(angle2) * radius, color);
    }
}

void render_circle_filled(float cx, float cy, float radius, Color color) {
    set_mode(GL_TRIANGLES);
    int segments = circle_segments(radius);
    float angle_step = 2.0f * 3.14159265f / segments;

    for (int i = 0; i < segments; i++) {
        float angle1 = i * angle_step;
        float angle2 = (i + 1) * angle_step;

        add_vertex(cx, cy, color);
        add_vertex(cx + cosf(angle1) * radius, cy + sinf(angle1) * radius, color);
        add_vertex(cx + cosf(angle2) * radius, cy + sinf(angle2) * radius, color);
    }
}

void render_triangle(float x1, float y1, float x2, float y2, float x3, float y3, Color color) {
    if (is_thick()) {
        set_mode(GL_TRIANGLES);
        add_thick_segment(x1, y1, x2, y2, color, 1);
        add_thick_segment(x2, y2, x3, y3, color, 1);
        add_thick_segment(x3, y3, x1, y1, color, 1);
        return;
    }
    set_mode(GL_LINES);
    add_vertex(x1, y1, color); add_vertex(x2, y2, color);
    add_vertex(x2, y2, color); add_vertex(x3, y3, color);
    add_vertex(x3, y3, color); add_vertex(x1, y1, color);
}

void render_triangle_filled(float x1, float y1, float x2, float y2, float x3, float y3, Color color) {
    set_mode(GL_TRIANGLES);
    add_vertex(x1, y1, color);
    add_vertex(x2, y2, color);
    add_vertex(x3, y3, color);
}

// --- Polygons, rounded rectangles, arcs ---

// Make room for `count` vertices so a primitive is never split by a flush
static void reserve(int count) {
    if (state.vertex_count + count > MAX_VERTICES) renderer_flush();
}

void render_polyline(const float* pts, int n, int closed, Color color) {
    if (!pts || n < 2) return;
    int segments = closed ? n : n - 1;
    if (is_thick()) {
        set_mode(GL_TRIANGLES);
        for (int i = 0; i < segments; i++) {
            int j = (i + 1) % n;
            reserve(6);
            add_thick_segment(pts[i * 2], pts[i * 2 + 1], pts[j * 2], pts[j * 2 + 1], color, 1);
        }
        return;
    }
    set_mode(GL_LINES);
    for (int i = 0; i < segments; i++) {
        int j = (i + 1) % n;
        reserve(2);
        add_vertex(pts[i * 2], pts[i * 2 + 1], color);
        add_vertex(pts[j * 2], pts[j * 2 + 1], color);
    }
}

static void emit_triangle(const float* p, int a, int b, int c, Color color) {
    reserve(3);
    add_vertex(p[a * 2], p[a * 2 + 1], color);
    add_vertex(p[b * 2], p[b * 2 + 1], color);
    add_vertex(p[c * 2], p[c * 2 + 1], color);
}

static double cross3(const float* p, int a, int b, int c) {
    return ((double)p[b * 2] - p[a * 2]) * ((double)p[c * 2 + 1] - p[a * 2 + 1]) -
           ((double)p[b * 2 + 1] - p[a * 2 + 1]) * ((double)p[c * 2] - p[a * 2]);
}

// Corner b turns the "wrong" way by more than the rounding noise of float
// coordinates of magnitude `coord_max` (dense curves are noisy in float32)
static int is_reflex(const float* p, int a, int b, int c, double coord_max) {
    double abx = (double)p[b * 2] - p[a * 2], aby = (double)p[b * 2 + 1] - p[a * 2 + 1];
    double bcx = (double)p[c * 2] - p[b * 2], bcy = (double)p[c * 2 + 1] - p[b * 2 + 1];
    double noise = 1e-6 * coord_max * (sqrt(abx * abx + aby * aby) + sqrt(bcx * bcx + bcy * bcy));
    return cross3(p, a, b, c) < -noise;
}

static int point_in_triangle(const float* p, int pt, int a, int b, int c) {
    // Inside or on an edge of the (positively oriented) triangle abc
    return cross3(p, a, b, pt) >= 0 && cross3(p, b, c, pt) >= 0 && cross3(p, c, a, pt) >= 0;
}

// Filled simple polygon (convex or concave, no self-intersections) by ear
// clipping. Self-intersecting input still draws something, just not exactly.
void render_polygon_filled(const float* pts, int n, Color color) {
    if (!pts || n < 3) return;
    set_mode(GL_TRIANGLES);

    int* idx = (int*)malloc((size_t)n * sizeof(int));
    if (!idx) return;

    // Orient the vertex ring so convex corners have a positive cross product
    double area = 0.0;
    for (int i = 0; i < n; i++) {
        int j = (i + 1) % n;
        area += (double)pts[i * 2] * pts[j * 2 + 1] - (double)pts[j * 2] * pts[i * 2 + 1];
    }
    for (int i = 0; i < n; i++) idx[i] = area >= 0.0 ? i : n - 1 - i;

    // Convex polygons (the common case: circles, regular shapes) are a fan
    double coord_max = 1.0;
    for (int i = 0; i < n * 2; i++) {
        double v = fabs((double)pts[i]);
        if (v > coord_max) coord_max = v;
    }
    int convex = 1;
    for (int i = 0; i < n && convex; i++) {
        if (is_reflex(pts, idx[(i + n - 1) % n], idx[i], idx[(i + 1) % n], coord_max)) convex = 0;
    }

    int m = convex ? 3 : n;
    if (convex) {
        for (int i = 1; i + 1 < n; i++) emit_triangle(pts, idx[0], idx[i], idx[i + 1], color);
        free(idx);
        return;
    }

    int start = 0;
    while (m > 3) {
        int clipped = 0;
        for (int step = 0; step < m; step++) {
            int i = (start + step) % m;
            int a = idx[(i + m - 1) % m], b = idx[i], c = idx[(i + 1) % m];
            if (cross3(pts, a, b, c) <= 0.0) continue;  // reflex or flat corner
            int ear = 1;
            for (int k = 0; k < m && ear; k++) {
                int v = idx[k];
                if (v == a || v == b || v == c) continue;
                if (point_in_triangle(pts, v, a, b, c)) ear = 0;
            }
            if (!ear) continue;
            emit_triangle(pts, a, b, c, color);
            memmove(&idx[i], &idx[i + 1], (size_t)(m - i - 1) * sizeof(int));
            m--;
            start = i > 0 ? i - 1 : 0;  // the neighbours may have become ears
            clipped = 1;
            break;
        }
        if (!clipped) break;  // degenerate / self-intersecting: fan the rest
    }
    for (int i = 1; i + 1 < m; i++) emit_triangle(pts, idx[0], idx[i], idx[i + 1], color);
    free(idx);
}

// Points of an arc (degrees, 0 = +x, clockwise on screen since y points down)
static int arc_points(float* out, int max_points, float cx, float cy, float radius,
                      float start_deg, float end_deg) {
    float span = end_deg - start_deg;
    float full = fabsf(span);
    int segments = (int)ceilf(circle_segments(radius) * (full / 360.0f));
    if (segments < 1) segments = 1;
    if (segments > max_points - 1) segments = max_points - 1;
    float step = span / segments * 3.14159265f / 180.0f;
    float a0 = start_deg * 3.14159265f / 180.0f;
    for (int i = 0; i <= segments; i++) {
        out[i * 2] = cx + cosf(a0 + step * i) * radius;
        out[i * 2 + 1] = cy + sinf(a0 + step * i) * radius;
    }
    return segments + 1;
}

#define ARC_MAX_POINTS 257

void render_arc(float cx, float cy, float radius, float start_deg, float end_deg, Color color) {
    float pts[ARC_MAX_POINTS * 2];
    int n = arc_points(pts, ARC_MAX_POINTS, cx, cy, radius, start_deg, end_deg);
    render_polyline(pts, n, 0, color);
}

void render_arc_filled(float cx, float cy, float radius, float start_deg, float end_deg, Color color) {
    float pts[ARC_MAX_POINTS * 2];
    int n = arc_points(pts, ARC_MAX_POINTS, cx, cy, radius, start_deg, end_deg);
    set_mode(GL_TRIANGLES);
    for (int i = 0; i + 1 < n; i++) {
        reserve(3);
        add_vertex(cx, cy, color);
        add_vertex(pts[i * 2], pts[i * 2 + 1], color);
        add_vertex(pts[i * 2 + 2], pts[i * 2 + 3], color);
    }
}

// Outline points of a rounded rectangle, clockwise from the top-left corner
static int rounded_rect_points(float* out, float x, float y, float w, float h, float radius) {
    float max_r = (w < h ? w : h) * 0.5f;
    if (radius > max_r) radius = max_r;
    if (radius < 0.0f) radius = 0.0f;
    int per_corner = circle_segments(radius) / 4;
    if (per_corner < 2) per_corner = 2;
    if (radius == 0.0f) per_corner = 0;

    const float cxs[4] = { x + w - radius, x + w - radius, x + radius, x + radius };
    const float cys[4] = { y + radius, y + h - radius, y + h - radius, y + radius };
    const float starts[4] = { 270.0f, 0.0f, 90.0f, 180.0f };
    int n = 0;
    for (int c = 0; c < 4; c++) {
        for (int i = 0; i <= per_corner; i++) {
            float a = (starts[c] + 90.0f * (per_corner ? (float)i / per_corner : 0.0f)) * 3.14159265f / 180.0f;
            out[n * 2] = cxs[c] + cosf(a) * radius;
            out[n * 2 + 1] = cys[c] + sinf(a) * radius;
            n++;
            if (per_corner == 0) break;
        }
    }
    return n;
}

void render_rect_rounded(float x, float y, float w, float h, float radius, Color color) {
    float pts[4 * 17 * 2];
    int n = rounded_rect_points(pts, x, y, w, h, radius);
    render_polyline(pts, n, 1, color);
}

void render_rect_rounded_filled(float x, float y, float w, float h, float radius, Color color) {
    float pts[4 * 17 * 2];
    int n = rounded_rect_points(pts, x, y, w, h, radius);
    // Convex: a fan from the center
    set_mode(GL_TRIANGLES);
    float mx = x + w * 0.5f, my = y + h * 0.5f;
    for (int i = 0; i < n; i++) {
        int j = (i + 1) % n;
        reserve(3);
        add_vertex(mx, my, color);
        add_vertex(pts[i * 2], pts[i * 2 + 1], color);
        add_vertex(pts[j * 2], pts[j * 2 + 1], color);
    }
}

// --- Active batch tracking (draw-order preservation) ---

void renderer_switch_batch(ActiveBatchType new_batch) {
    if (g_active_batch == new_batch) return;

    // Flush the previously-active batch so its geometry renders first
    switch (g_active_batch) {
        case BATCH_PRIMITIVES: renderer_flush(); break;
        case BATCH_TEXTURES:   texture_renderer_flush(); break;
        case BATCH_TEXT:       text_renderer_flush(); break;
        default: break;
    }

    g_active_batch = new_batch;
}

// --- Shared UI mode state ---

static int g_ui_mode = 0;

int renderer_is_ui_mode(void) {
    return g_ui_mode;
}

void renderer_get_ui_projection(float* out, int screen_width, int screen_height) {
    float sw = (float)screen_width;
    float sh = (float)screen_height;
    // Plain orthographic projection (no camera transform)
    out[0]  =  2.0f / sw; out[1]  =  0.0f;       out[2]  = 0.0f;  out[3]  = 0.0f;
    out[4]  =  0.0f;      out[5]  = -2.0f / sh;  out[6]  = 0.0f;  out[7]  = 0.0f;
    out[8]  =  0.0f;      out[9]  =  0.0f;       out[10] = -1.0f; out[11] = 0.0f;
    out[12] = -1.0f;      out[13] =  1.0f;       out[14] =  0.0f; out[15] = 1.0f;
}

// --- UI Rendering (screen-space, ignores camera) ---

void renderer_begin_ui(int screen_width, int screen_height) {
    // Flush any pending world-space geometry first
    renderer_flush();
    texture_renderer_flush();
    text_renderer_flush();
    g_active_batch = BATCH_NONE;

    // Enter UI mode
    g_ui_mode = 1;

    // Update screen dimensions for ALL renderers
    state.screen_width = screen_width;
    state.screen_height = screen_height;
    texture_renderer_set_screen_size(screen_width, screen_height);
    text_renderer_set_screen_size(screen_width, screen_height);

    // Plain orthographic projection (no camera transform)
    renderer_compute_projection(state.projection, screen_width, screen_height);
}

void renderer_end_ui(void) {
    // Flush ALL UI geometry
    renderer_flush();
    texture_renderer_flush();
    text_renderer_flush();
    g_active_batch = BATCH_NONE;

    // Exit UI mode
    g_ui_mode = 0;

    // Restore camera projection so subsequent draws use the camera again
    renderer_compute_projection(state.projection, state.screen_width, state.screen_height);
}

// --- Gradient Rectangle ---

void render_rect_gradient(float x, float y, float width, float height, Color top_color, Color bottom_color) {
    set_mode(GL_TRIANGLES);

    // First triangle (top-left, top-right, bottom-right)
    add_vertex(x,         y,          top_color);
    add_vertex(x + width, y,          top_color);
    add_vertex(x + width, y + height, bottom_color);

    // Second triangle (top-left, bottom-right, bottom-left)
    add_vertex(x,         y,          top_color);
    add_vertex(x + width, y + height, bottom_color);
    add_vertex(x,         y + height, bottom_color);
}

// --- Read Pixel (framebuffer readback) ---

void renderer_read_pixel(int x, int y, int screen_height, unsigned char* r, unsigned char* g, unsigned char* b, unsigned char* a) {
    // Make sure everything drawn so far has reached the framebuffer
    renderer_flush();
    texture_renderer_flush();
    text_renderer_flush();
    g_active_batch = BATCH_NONE;

    if (gl_ctx_current_context() == 0) {
        *r = *g = *b = *a = 0;
        return;
    }

    // OpenGL has origin at bottom-left, flip Y. Render targets are already
    // stored top-down (see renderer_compute_projection).
    int gl_y = target_active() ? y : screen_height - 1 - y;
    unsigned char pixel[4] = {0, 0, 0, 255};
    glReadPixels(x, gl_y, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, pixel);
    *r = pixel[0];
    *g = pixel[1];
    *b = pixel[2];
    *a = pixel[3];
}

// --- Render targets ---

static void flush_all(void) {
    renderer_flush();
    texture_renderer_flush();
    text_renderer_flush();
    g_active_batch = BATCH_NONE;
}

void renderer_compute_projection(float* out, int width, int height) {
    if (width <= 0 || height <= 0) {
        identity(out);
        return;
    }
    if (renderer_is_ui_mode()) {
        renderer_get_ui_projection(out, width, height);
    } else {
        camera_get_matrix(out, width, height);
    }
    if (target_active()) {
        // Negate the Y row: y = 0 lands on texture row 0
        out[1] = -out[1]; out[5] = -out[5]; out[9] = -out[9]; out[13] = -out[13];
    }
}

static void set_screen_size(int width, int height) {
    state.screen_width = width;
    state.screen_height = height;
    texture_renderer_set_screen_size(width, height);
    text_renderer_set_screen_size(width, height);
    renderer_compute_projection(state.projection, width, height);
}

int renderer_set_target(Texture* target) {
    if (gl_ctx_current_context() == 0) return target == NULL;

    GLuint fbo = 0;
    if (target) {
        fbo = texture_target_fbo(target);
        if (!fbo) return 0;
    }

    flush_all();

    // Leaving the window: remember its viewport and size (once)
    if (target && !target_active()) {
        glGetIntegerv(GL_VIEWPORT, g_saved_viewport);
        g_saved_width = state.screen_width;
        g_saved_height = state.screen_height;
    }

    if (target) {
        glBindFramebuffer(GL_FRAMEBUFFER, fbo);
        glViewport(0, 0, target->width, target->height);
        g_target = target;
        g_target_context = gl_ctx_current_context();
        set_screen_size(target->width, target->height);
    } else {
        int was_active = target_active();
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        g_target = NULL;
        g_target_context = 0;
        if (was_active) {
            glViewport(g_saved_viewport[0], g_saved_viewport[1], g_saved_viewport[2], g_saved_viewport[3]);
            set_screen_size(g_saved_width, g_saved_height);
        }
    }
    return 1;
}

Texture* renderer_get_target(void) {
    return target_active() ? g_target : NULL;
}

// --- Blending ---

void renderer_set_blend_mode(BlendMode mode) {
    if (mode == g_blend_mode) return;
    if (gl_ctx_current_context() != 0) flush_all();
    g_blend_mode = mode;
}

BlendMode renderer_get_blend_mode(void) {
    return g_blend_mode;
}

void renderer_apply_blend(void) {
    switch (g_blend_mode) {
    case BLEND_NONE:
        glDisable(GL_BLEND);
        return;
    case BLEND_ADD:
        glEnable(GL_BLEND);
        glBlendFuncSeparate(GL_SRC_ALPHA, GL_ONE, GL_ZERO, GL_ONE);
        return;
    case BLEND_MULTIPLY:
        glEnable(GL_BLEND);
        glBlendFuncSeparate(GL_DST_COLOR, GL_ONE_MINUS_SRC_ALPHA, GL_ZERO, GL_ONE);
        return;
    case BLEND_PREMULTIPLIED:
        glEnable(GL_BLEND);
        glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
        return;
    case BLEND_ALPHA:
    default:
        glEnable(GL_BLEND);
        // Separate alpha keeps render targets correctly composited
        glBlendFuncSeparate(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA, GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
        return;
    }
}
