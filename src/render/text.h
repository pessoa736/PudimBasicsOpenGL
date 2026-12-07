#ifndef TEXT_H
#define TEXT_H

#include <glad/glad.h>
#include <stddef.h>
#include "renderer.h"

// Codepoints baked into each font atlas: ASCII, Latin-1 Supplement, Latin
// Extended-A (Portuguese, Spanish, French, German, Polish, ...), typographic
// punctuation (dashes, quotes, bullet, ellipsis) and the euro sign.
// Codepoints outside these ranges (or missing from the font) draw as '?'.
#define FONT_NUM_GLYPHS (95 + 224 + 20 + 1)

typedef struct {
    float advance_x;
    float offset_x, offset_y;
    float width, height;
    float u0, v0, u1, v1;
    int present;  // 0 when the font has no glyph for this codepoint
} Glyph;

typedef struct {
    Glyph glyphs[FONT_NUM_GLYPHS];

    // Font info
    float font_size;
    float ascent;
    float descent;
    float line_gap;
    float line_height;

    // OpenGL texture atlas
    GLuint texture_id;
    int atlas_width;
    int atlas_height;

    // Raw font data (kept for re-rasterizing at different sizes)
    unsigned char* font_data;
    size_t font_data_size;

    // GL share group the atlas texture belongs to
    unsigned int group;
} Font;

// Load a TrueType font from file at a given pixel size
Font* font_load(const char* filepath, float size);

// Destroy font and free all resources
void font_destroy(Font* font);

// Change the font size (re-rasterizes the atlas)
int font_set_size(Font* font, float size);

// Render text at position with color
void render_text(Font* font, const char* text, float x, float y, Color color);

// Measure text dimensions without drawing
void text_measure(Font* font, const char* text, float* out_width, float* out_height);

// Create the text renderer's GL objects for the current context.
// Returns 0 on failure (see text_renderer_get_error). Optional: done lazily.
int text_renderer_init(void);
const char* text_renderer_get_error(void);

// Shutdown text rendering system
void text_renderer_shutdown(void);

// Flush pending text draws
void text_renderer_flush(void);

// Called by renderer_begin to update screen dimensions
void text_renderer_set_screen_size(int width, int height);

#endif // TEXT_H
