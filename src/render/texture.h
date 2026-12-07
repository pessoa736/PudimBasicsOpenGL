#ifndef TEXTURE_H
#define TEXTURE_H

#include <glad/glad.h>

typedef struct Texture {
    GLuint id;
    int width;
    int height;
    int channels;
    unsigned int group;   // GL share group the texture was created in
    int is_target;        // created with texture_create_target
    GLuint fbo;           // framebuffer object (render targets only)...
    unsigned int fbo_context;  // ...which belongs to this context (FBOs are not shared)
} Texture;

// Load texture from file (PNG, JPG, BMP, etc.)
Texture* texture_load(const char* filepath);

// Load texture with a specific color key (chroma key) set to transparent
Texture* texture_load_with_colorkey(const char* filepath, unsigned char r, unsigned char g, unsigned char b);

// Create texture from raw RGBA data
Texture* texture_create(int width, int height, unsigned char* data);

// Create an empty texture that can be drawn into (renderer_set_target).
// Its contents start transparent black; row 0 is the top, like loaded images.
Texture* texture_create_target(int width, int height);

// Framebuffer object of a render target in the current context (created on
// demand: FBOs are per context). Returns 0 if the texture is not a target or
// the framebuffer is incomplete.
GLuint texture_target_fbo(Texture* texture);

// Sampling: linear = 1 for smooth (bilinear) scaling, 0 for pixel art (nearest)
void texture_set_filter(Texture* texture, int linear);

// Wrapping for UVs outside 0..1: GL_CLAMP_TO_EDGE, GL_REPEAT or GL_MIRRORED_REPEAT
void texture_set_wrap(Texture* texture, GLenum mode);

// Destroy texture and free resources
void texture_destroy(Texture* texture);

// True while the texture's OpenGL context (share group) is alive
int texture_is_valid(const Texture* texture);

// Bind texture for rendering
void texture_bind(Texture* texture, unsigned int slot);

// Unbind texture
void texture_unbind(void);

// Draw textured quad
void render_texture(Texture* texture, float x, float y, float width, float height);

// Draw textured quad with tint color
void render_texture_tinted(Texture* texture, float x, float y, float width, float height, 
                           float r, float g, float b, float a);

// Draw textured quad with rotation (angle in degrees)
void render_texture_rotated(Texture* texture, float x, float y, float width, float height, 
                            float angle);

// Draw textured quad with rotation and tint
void render_texture_ex(Texture* texture, float x, float y, float width, float height,
                       float angle, float origin_x, float origin_y,
                       float r, float g, float b, float a);

// Draw an arbitrary quad: 4 corners (x, y) and their UVs, in order
// (e.g. top-left, top-right, bottom-right, bottom-left)
void render_texture_quad(Texture* texture, const float xy[8], const float uv[8],
                         float r, float g, float b, float a);

// Draw a portion of a texture (for sprite sheets)
void render_texture_region(Texture* texture, 
                           float x, float y, float width, float height,
                           float src_x, float src_y, float src_width, float src_height);

// Draw a portion with rotation and tint
void render_texture_region_ex(Texture* texture,
                              float x, float y, float width, float height,
                              float src_x, float src_y, float src_width, float src_height,
                              float angle, float origin_x, float origin_y,
                              float r, float g, float b, float a);

// Create the texture renderer's GL objects for the current context.
// Returns 0 on failure (see texture_renderer_get_error). Optional: done lazily.
int texture_renderer_init(void);
const char* texture_renderer_get_error(void);

// Shutdown texture rendering system
void texture_renderer_shutdown(void);

// Flush any pending texture draws
void texture_renderer_flush(void);

// Called by renderer_begin to update screen dimensions
void texture_renderer_set_screen_size(int width, int height);

#endif // TEXTURE_H
