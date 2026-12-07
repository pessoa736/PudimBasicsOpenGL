#define STB_TRUETYPE_IMPLEMENTATION
#include "stb/stb_truetype.h"
#include "../util/log.h"

#include "text.h"
#include "camera.h"
#include "renderer.h"
#include "gl_context.h"
#include "ui.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

// Text renderer shader sources (uses texture + color like texture.c)
static const char text_vertex_shader_source[] =
    "#version 330 core\n"
    "layout (location = 0) in vec2 aPos;\n"
    "layout (location = 1) in vec2 aTexCoord;\n"
    "layout (location = 2) in vec4 aColor;\n"
    "out vec2 TexCoord;\n"
    "out vec4 Color;\n"
    "uniform mat4 projection;\n"
    "void main() {\n"
    "    gl_Position = projection * vec4(aPos, 0.0, 1.0);\n"
    "    TexCoord = aTexCoord;\n"
    "    Color = aColor;\n"
    "}\n";

static const char text_fragment_shader_source[] =
    "#version 330 core\n"
    "in vec2 TexCoord;\n"
    "in vec4 Color;\n"
    "out vec4 FragColor;\n"
    "uniform sampler2D fontAtlas;\n"
    "void main() {\n"
    "    float alpha = texture(fontAtlas, TexCoord).r;\n"
    "    FragColor = vec4(Color.rgb, Color.a * alpha);\n"
    "    if (FragColor.a < 0.01) discard;\n"
    "}\n";

// Text renderer state
#define TEXT_MAX_VERTICES 65536
#define TEXT_VERTEX_SIZE 8  // x, y, u, v, r, g, b, a

static GlPipeline g_pipeline = {
    .name = "Text",
    .vertex_src = text_vertex_shader_source,
    .fragment_src = text_fragment_shader_source,
    .texture_uniform = "fontAtlas",
    .attrib_sizes = {2, 2, 4, 0},
    .stride_floats = TEXT_VERTEX_SIZE,
    .buffer_bytes = TEXT_MAX_VERTICES * TEXT_VERTEX_SIZE * sizeof(float),
    .on_create = NULL,
};

typedef struct {
    float vertices[TEXT_MAX_VERTICES * TEXT_VERTEX_SIZE];
    int vertex_count;
    GLuint current_texture;
    int screen_width;
    int screen_height;
} TextRendererState;

static TextRendererState text_state = {0};

int text_renderer_init(void) {
    return gl_pipeline_acquire(&g_pipeline) != NULL;
}

const char* text_renderer_get_error(void) {
    return g_pipeline.error;
}

void text_renderer_shutdown(void) {
    // GL objects are released per context by the window module
    text_state.vertex_count = 0;
    text_state.current_texture = 0;
}

void text_renderer_flush(void) {
    if (text_state.vertex_count == 0) return;

    GlPipelineSlot* slot = gl_pipeline_acquire(&g_pipeline);
    if (!slot) {
        text_state.vertex_count = 0;
        return;
    }

    renderer_apply_blend();

    float projection[16];
    renderer_compute_projection(projection, text_state.screen_width, text_state.screen_height);

    glUseProgram(slot->program);
    glUniformMatrix4fv(slot->loc_projection, 1, GL_FALSE, projection);
    glUniform1i(slot->loc_texture, 0);

    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, text_state.current_texture);

    glBindVertexArray(slot->vao);
    glBindBuffer(GL_ARRAY_BUFFER, slot->vbo);
    glBufferSubData(GL_ARRAY_BUFFER, 0, text_state.vertex_count * TEXT_VERTEX_SIZE * sizeof(float), text_state.vertices);

    glDrawArrays(GL_TRIANGLES, 0, text_state.vertex_count);

    glBindBuffer(GL_ARRAY_BUFFER, 0);
    glBindVertexArray(0);
    glUseProgram(0);

    text_state.vertex_count = 0;
}

void text_renderer_set_screen_size(int width, int height) {
    text_state.screen_width = width;
    text_state.screen_height = height;
}

// Helper to add a textured vertex for text rendering
static void add_text_vertex(float x, float y, float u, float v, float r, float g, float b, float a) {
    if (text_state.vertex_count >= TEXT_MAX_VERTICES) {
        text_renderer_flush();
    }

    int idx = text_state.vertex_count * TEXT_VERTEX_SIZE;
    text_state.vertices[idx + 0] = x;
    text_state.vertices[idx + 1] = y;
    text_state.vertices[idx + 2] = u;
    text_state.vertices[idx + 3] = v;
    text_state.vertices[idx + 4] = r;
    text_state.vertices[idx + 5] = g;
    text_state.vertices[idx + 6] = b;
    text_state.vertices[idx + 7] = a;
    text_state.vertex_count++;
}

// Called before each glyph: binds the atlas and guarantees room for a whole
// glyph quad so a flush never splits its triangles.
static void ensure_font_texture(GLuint texture_id) {
    if (text_state.current_texture != texture_id ||
        text_state.vertex_count + 6 > TEXT_MAX_VERTICES) {
        text_renderer_flush();
        text_state.current_texture = texture_id;
    }
}

// ── Glyph ranges and UTF-8 ─────────────────────────────────────────────────

typedef struct { unsigned int first, last; } GlyphRange;

// Must add up to FONT_NUM_GLYPHS (see text.h)
static const GlyphRange GLYPH_RANGES[] = {
    { 0x0020, 0x007E },  // ASCII
    { 0x00A0, 0x017F },  // Latin-1 Supplement + Latin Extended-A
    { 0x2013, 0x2026 },  // dashes, quotes, bullet, ellipsis
    { 0x20AC, 0x20AC },  // euro sign
};
#define GLYPH_RANGE_COUNT ((int)(sizeof(GLYPH_RANGES) / sizeof(GLYPH_RANGES[0])))

// Index into Font.glyphs for a codepoint, or -1 if it is not baked
static int glyph_index(unsigned int cp) {
    int base = 0;
    for (int r = 0; r < GLYPH_RANGE_COUNT; r++) {
        if (cp >= GLYPH_RANGES[r].first && cp <= GLYPH_RANGES[r].last) {
            return base + (int)(cp - GLYPH_RANGES[r].first);
        }
        base += (int)(GLYPH_RANGES[r].last - GLYPH_RANGES[r].first + 1);
    }
    return -1;
}

// Glyph to draw for a codepoint: missing ones fall back to '?'.
// Control characters (other than the ones handled by the caller) draw nothing.
static const Glyph* font_glyph(const Font* font, unsigned int cp) {
    if (cp < 0x20 || (cp >= 0x7F && cp < 0xA0)) return NULL;
    int idx = glyph_index(cp);
    if (idx < 0 || !font->glyphs[idx].present) idx = glyph_index('?');
    return &font->glyphs[idx];
}

// Decode one UTF-8 codepoint and advance *p. Invalid or truncated sequences
// consume one byte and return U+FFFD (drawn as '?').
static unsigned int utf8_next(const char** p) {
    const unsigned char* s = (const unsigned char*)*p;
    unsigned int c = s[0];
    int len;
    unsigned int cp;

    if (c < 0x80) { *p += 1; return c; }
    else if ((c & 0xE0) == 0xC0) { len = 2; cp = c & 0x1F; }
    else if ((c & 0xF0) == 0xE0) { len = 3; cp = c & 0x0F; }
    else if ((c & 0xF8) == 0xF0) { len = 4; cp = c & 0x07; }
    else { *p += 1; return 0xFFFD; }

    for (int i = 1; i < len; i++) {
        if ((s[i] & 0xC0) != 0x80) { *p += 1; return 0xFFFD; }
        cp = (cp << 6) | (s[i] & 0x3F);
    }
    // Reject overlong encodings, surrogates and out-of-range values
    static const unsigned int min_cp[5] = { 0, 0, 0x80, 0x800, 0x10000 };
    if (cp < min_cp[len] || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) {
        *p += 1;
        return 0xFFFD;
    }
    *p += len;
    return cp;
}

// Rasterize font atlas at a given size using stb_truetype
static int rasterize_font(Font* font, float size) {
    stbtt_fontinfo info;
    if (!stbtt_InitFont(&info, font->font_data, stbtt_GetFontOffsetForIndex(font->font_data, 0))) {
        PB_LOG_WARN("Text", "invalid font data");
        return 0;
    }

    float scale = stbtt_ScaleForPixelHeight(&info, size);

    int ascent, descent, line_gap;
    stbtt_GetFontVMetrics(&info, &ascent, &descent, &line_gap);
    font->ascent = ascent * scale;
    font->descent = descent * scale;
    font->line_gap = line_gap * scale;
    font->line_height = font->ascent - font->descent + font->line_gap;
    font->font_size = size;

    // Pack every glyph range. The atlas side is estimated from the glyph
    // area (2x oversampling) and doubled until everything fits.
    stbtt_packedchar packed[FONT_NUM_GLYPHS];
    stbtt_pack_range ranges[GLYPH_RANGE_COUNT];
    int base = 0;
    for (int r = 0; r < GLYPH_RANGE_COUNT; r++) {
        memset(&ranges[r], 0, sizeof(ranges[r]));
        ranges[r].font_size = size;
        ranges[r].first_unicode_codepoint_in_range = (int)GLYPH_RANGES[r].first;
        ranges[r].num_chars = (int)(GLYPH_RANGES[r].last - GLYPH_RANGES[r].first + 1);
        ranges[r].chardata_for_range = &packed[base];
        base += ranges[r].num_chars;
    }

    double cell = size * 2.0 + 2.0;
    double area = cell * cell * FONT_NUM_GLYPHS * 0.6;
    int side = 256;
    while ((double)side * side < area && side < 8192) side *= 2;

    unsigned char* atlas_bitmap = NULL;
    int packed_ok = 0;
    for (; side <= 8192; side *= 2) {
        atlas_bitmap = (unsigned char*)calloc((size_t)side * side, 1);
        if (!atlas_bitmap) {
            PB_LOG_ERROR("Text", "out of memory allocating the font atlas");
            return 0;
        }
        stbtt_pack_context pack_ctx;
        if (!stbtt_PackBegin(&pack_ctx, atlas_bitmap, side, side, 0, 1, NULL)) {
            PB_LOG_ERROR("Text", "failed to begin font packing");
            free(atlas_bitmap);
            return 0;
        }
        stbtt_PackSetOversampling(&pack_ctx, 2, 2);
        stbtt_PackSetSkipMissingCodepoints(&pack_ctx, 1);
        packed_ok = stbtt_PackFontRanges(&pack_ctx, font->font_data, 0, ranges, GLYPH_RANGE_COUNT);
        stbtt_PackEnd(&pack_ctx);
        if (packed_ok) break;
        free(atlas_bitmap);
        atlas_bitmap = NULL;
    }
    if (!packed_ok) {
        PB_LOG_WARN("Text", "failed to pack glyphs (font size %.0f too large?)", size);
        return 0;
    }
    int atlas_w = side, atlas_h = side;

    // Extract per-glyph metrics
    base = 0;
    for (int r = 0; r < GLYPH_RANGE_COUNT; r++) {
        for (unsigned int cp = GLYPH_RANGES[r].first; cp <= GLYPH_RANGES[r].last; cp++, base++) {
            stbtt_packedchar* pc = &packed[base];
            Glyph* g = &font->glyphs[base];
            g->present = stbtt_FindGlyphIndex(&info, (int)cp) != 0;
            g->advance_x = pc->xadvance;
            g->offset_x = pc->xoff;
            g->offset_y = pc->yoff;
            g->width = pc->xoff2 - pc->xoff;
            g->height = pc->yoff2 - pc->yoff;
            g->u0 = (float)pc->x0 / atlas_w;
            g->v0 = (float)pc->y0 / atlas_h;
            g->u1 = (float)pc->x1 / atlas_w;
            g->v1 = (float)pc->y1 / atlas_h;
        }
    }

    // Create or update OpenGL texture. A texture from a context that no
    // longer exists is stale: allocate a new one in the current context.
    if (font->texture_id != 0 && !gl_ctx_group_alive(font->group)) {
        font->texture_id = 0;
    }
    if (font->texture_id == 0) {
        glGenTextures(1, &font->texture_id);
        font->group = gl_ctx_current_group();
    }

    glBindTexture(GL_TEXTURE_2D, font->texture_id);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

    // Upload single-channel (RED) texture
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RED, atlas_w, atlas_h, 0, GL_RED, GL_UNSIGNED_BYTE, atlas_bitmap);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);

    glBindTexture(GL_TEXTURE_2D, 0);

    font->atlas_width = atlas_w;
    font->atlas_height = atlas_h;

    free(atlas_bitmap);
    return 1;
}

Font* font_load(const char* filepath, float size) {
    // Read font file
    FILE* f = fopen(filepath, "rb");
    if (!f) {
        PB_LOG_WARN("Text", "could not open font file: %s", filepath);
        return NULL;
    }

    fseek(f, 0, SEEK_END);
    long file_size = ftell(f);
    fseek(f, 0, SEEK_SET);

    if (file_size <= 0) {
        PB_LOG_WARN("Text", "font file is empty: %s", filepath);
        fclose(f);
        return NULL;
    }

    unsigned char* font_data = (unsigned char*)malloc(file_size);
    if (!font_data) {
        PB_LOG_ERROR("Text", "out of memory reading font data");
        fclose(f);
        return NULL;
    }

    size_t read = fread(font_data, 1, file_size, f);
    fclose(f);

    if ((long)read != file_size) {
        PB_LOG_WARN("Text", "failed to read font file: %s", filepath);
        free(font_data);
        return NULL;
    }

    if (gl_ctx_current_context() == 0) {
        PB_LOG_WARN("Text", "no OpenGL context: create a window first");
        free(font_data);
        return NULL;
    }

    Font* font = (Font*)calloc(1, sizeof(Font));
    if (!font) {
        free(font_data);
        return NULL;
    }

    font->font_data = font_data;
    font->font_data_size = file_size;
    font->texture_id = 0;

    if (!rasterize_font(font, size)) {
        free(font_data);
        free(font);
        return NULL;
    }

    PB_LOG_INFO("Text", "loaded font %s (size %.0f)", filepath, size);
    return font;
}

void font_destroy(Font* font) {
    if (!font) return;

    ui_font_destroyed(font);

    // If the owning context is gone, the atlas is already freed
    if (font->texture_id && gl_ctx_group_alive(font->group)) {
        if (text_state.current_texture == font->texture_id) {
            text_renderer_flush();
            text_state.current_texture = 0;
        }
        glDeleteTextures(1, &font->texture_id);
    }
    if (font->font_data) {
        free(font->font_data);
    }
    free(font);
}

int font_set_size(Font* font, float size) {
    if (!font || size <= 0) return 0;
    if (font->font_size == size && gl_ctx_group_alive(font->group)) return 1;
    if (gl_ctx_current_context() == 0) return 0;

    // The atlas is about to be replaced: draw pending text that uses it
    if (text_state.current_texture == font->texture_id) {
        text_renderer_flush();
    }
    return rasterize_font(font, size);
}

void render_text(Font* font, const char* text, float x, float y, Color color) {
    if (!font || !text || gl_ctx_current_context() == 0) return;

    // Font used in a new context (e.g. window recreated): rebuild its atlas
    if (!gl_ctx_group_alive(font->group)) {
        if (!rasterize_font(font, font->font_size)) return;
    }

    renderer_switch_batch(BATCH_TEXT);

    float cursor_x = x;
    float cursor_y = y + font->ascent;

    const char* p = text;
    while (*p) {
        unsigned int cp = utf8_next(&p);

        if (cp == '\n') {
            cursor_x = x;
            cursor_y += font->line_height;
            continue;
        }
        if (cp == '\t') {
            cursor_x += font->glyphs[glyph_index(' ')].advance_x * 4;
            continue;
        }

        const Glyph* g = font_glyph(font, cp);
        if (!g) continue;

        if (g->width > 0 && g->height > 0) {
            ensure_font_texture(font->texture_id);

            float gx = cursor_x + g->offset_x;
            float gy = cursor_y + g->offset_y;
            float gw = g->width;
            float gh = g->height;

            // First triangle (top-left, top-right, bottom-right)
            add_text_vertex(gx, gy, g->u0, g->v0, color.r, color.g, color.b, color.a);
            add_text_vertex(gx + gw, gy, g->u1, g->v0, color.r, color.g, color.b, color.a);
            add_text_vertex(gx + gw, gy + gh, g->u1, g->v1, color.r, color.g, color.b, color.a);

            // Second triangle (top-left, bottom-right, bottom-left)
            add_text_vertex(gx, gy, g->u0, g->v0, color.r, color.g, color.b, color.a);
            add_text_vertex(gx + gw, gy + gh, g->u1, g->v1, color.r, color.g, color.b, color.a);
            add_text_vertex(gx, gy + gh, g->u0, g->v1, color.r, color.g, color.b, color.a);
        }

        cursor_x += g->advance_x;
    }
}

void text_measure(Font* font, const char* text, float* out_width, float* out_height) {
    if (!font || !text) {
        if (out_width) *out_width = 0;
        if (out_height) *out_height = 0;
        return;
    }

    float max_width = 0;
    float cursor_x = 0;
    int line_count = 1;

    const char* p = text;
    while (*p) {
        unsigned int cp = utf8_next(&p);

        if (cp == '\n') {
            if (cursor_x > max_width) max_width = cursor_x;
            cursor_x = 0;
            line_count++;
            continue;
        }
        if (cp == '\t') {
            cursor_x += font->glyphs[glyph_index(' ')].advance_x * 4;
            continue;
        }

        const Glyph* g = font_glyph(font, cp);
        if (g) cursor_x += g->advance_x;
    }

    if (cursor_x > max_width) max_width = cursor_x;

    if (out_width) *out_width = max_width;
    if (out_height) *out_height = line_count * font->line_height;
}
