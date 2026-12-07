#define STB_IMAGE_IMPLEMENTATION
#include "stb/stb_image.h"
#include "../util/log.h"

#include "texture.h"
#include "camera.h"
#include "renderer.h"
#include "gl_context.h"
#include "shader.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

// Texture shader sources
static const char texture_vertex_shader_source[] =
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

static const char texture_fragment_shader_source[] =
    "#version 330 core\n"
    "in vec2 TexCoord;\n"
    "in vec4 Color;\n"
    "out vec4 FragColor;\n"
    "uniform sampler2D textureSampler;\n"
    "void main() {\n"
    "    vec4 texColor = texture(textureSampler, TexCoord);\n"
    "    FragColor = texColor * Color;\n"
    "    if (FragColor.a < 0.001) discard;\n"
    "}\n";

// Texture renderer state
#define TEXTURE_MAX_VERTICES 65536
#define TEXTURE_VERTEX_SIZE 8  // x, y, u, v, r, g, b, a

static GlPipeline g_pipeline = {
    .name = "Texture",
    .vertex_src = texture_vertex_shader_source,
    .fragment_src = texture_fragment_shader_source,
    .texture_uniform = "textureSampler",
    .attrib_sizes = {2, 2, 4, 0},
    .stride_floats = TEXTURE_VERTEX_SIZE,
    .buffer_bytes = TEXTURE_MAX_VERTICES * TEXTURE_VERTEX_SIZE * sizeof(float),
    .on_create = NULL,
};

typedef struct {
    float vertices[TEXTURE_MAX_VERTICES * TEXTURE_VERTEX_SIZE];
    int vertex_count;
    GLuint current_texture;
    int screen_width;
    int screen_height;
} TextureRendererState;

static TextureRendererState tex_state = {0};

int texture_renderer_init(void) {
    return gl_pipeline_acquire(&g_pipeline) != NULL;
}

const char* texture_renderer_get_error(void) {
    return g_pipeline.error;
}

void texture_renderer_shutdown(void) {
    // GL objects are released per context by the window module
    tex_state.vertex_count = 0;
    tex_state.current_texture = 0;
}

void texture_renderer_flush(void) {
    if (tex_state.vertex_count == 0) return;

    GlPipelineSlot* slot = gl_pipeline_acquire(&g_pipeline);
    if (!slot) {
        tex_state.vertex_count = 0;
        return;
    }
    
    renderer_apply_blend();

    float projection[16];
    renderer_compute_projection(projection, tex_state.screen_width, tex_state.screen_height);

    // A custom shader (shader:use()) replaces the built-in one
    GLuint program = slot->program;
    GLint loc_projection = slot->loc_projection;
    GLint loc_texture = slot->loc_texture;
    Shader* custom = shader_get_active();
    if (custom) {
        program = custom->program;
        loc_projection = glGetUniformLocation(program, "projection");
        loc_texture = glGetUniformLocation(program, "textureSampler");
    }

    glUseProgram(program);
    if (loc_projection >= 0) glUniformMatrix4fv(loc_projection, 1, GL_FALSE, projection);
    if (loc_texture >= 0) glUniform1i(loc_texture, 0);
    
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, tex_state.current_texture);
    
    glBindVertexArray(slot->vao);
    glBindBuffer(GL_ARRAY_BUFFER, slot->vbo);
    glBufferSubData(GL_ARRAY_BUFFER, 0, tex_state.vertex_count * TEXTURE_VERTEX_SIZE * sizeof(float), tex_state.vertices);
    
    glDrawArrays(GL_TRIANGLES, 0, tex_state.vertex_count);
    
    glBindBuffer(GL_ARRAY_BUFFER, 0);
    glBindVertexArray(0);
    if (custom) glUseProgram(custom->program);  // keep set_* calls working
    else glUseProgram(0);
    
    tex_state.vertex_count = 0;
}

// Helper to add textured vertex
static void add_texture_vertex(float x, float y, float u, float v, float r, float g, float b, float a) {
    if (tex_state.vertex_count >= TEXTURE_MAX_VERTICES) {
        texture_renderer_flush();
    }
    
    int idx = tex_state.vertex_count * TEXTURE_VERTEX_SIZE;
    tex_state.vertices[idx + 0] = x;
    tex_state.vertices[idx + 1] = y;
    tex_state.vertices[idx + 2] = u;
    tex_state.vertices[idx + 3] = v;
    tex_state.vertices[idx + 4] = r;
    tex_state.vertices[idx + 5] = g;
    tex_state.vertices[idx + 6] = b;
    tex_state.vertices[idx + 7] = a;
    tex_state.vertex_count++;
}

// Called before each quad: binds the texture and guarantees room for a whole
// quad so a flush never splits its triangles.
static void ensure_texture(GLuint texture_id) {
    if (tex_state.current_texture != texture_id ||
        tex_state.vertex_count + 6 > TEXTURE_MAX_VERTICES) {
        texture_renderer_flush();
        tex_state.current_texture = texture_id;
    }
}

// --- Texture Loading ---

Texture* texture_load(const char* filepath) {
    stbi_set_flip_vertically_on_load(0); // Don't flip - we handle Y in projection
    
    int width, height, channels;
    unsigned char* data = stbi_load(filepath, &width, &height, &channels, 4); // Force RGBA
    
    if (!data) {
        PB_LOG_WARN("Texture", "failed to load %s: %s", filepath, stbi_failure_reason());
        return NULL;
    }
    
    Texture* texture = texture_create(width, height, data);
    stbi_image_free(data);
    
    if (texture) {
        texture->channels = channels;
        PB_LOG_INFO("Texture", "loaded %s (%dx%d, %d channels)", filepath, width, height, channels);
    }
    
    return texture;
}

Texture* texture_load_with_colorkey(const char* filepath, unsigned char r, unsigned char g, unsigned char b) {
    stbi_set_flip_vertically_on_load(0);
    
    int width, height, channels;
    unsigned char* data = stbi_load(filepath, &width, &height, &channels, 4); // Force RGBA
    
    if (!data) {
        PB_LOG_WARN("Texture", "failed to load %s: %s", filepath, stbi_failure_reason());
        return NULL;
    }
    
    // Apply chroma key (make matching pixels fully transparent)
    for (int i = 0; i < width * height * 4; i += 4) {
        if (data[i] == r && data[i+1] == g && data[i+2] == b) {
            data[i+3] = 0;
        }
    }
    
    Texture* texture = texture_create(width, height, data);
    stbi_image_free(data);
    
    if (texture) {
        texture->channels = channels;
        PB_LOG_INFO("Texture", "loaded with colorkey %s (%dx%d)", filepath, width, height);
    }
    
    return texture;
}

Texture* texture_create(int width, int height, unsigned char* data) {
    if (gl_ctx_current_context() == 0) {
        PB_LOG_WARN("Texture", "no OpenGL context: create a window first");
        return NULL;
    }
    if (width <= 0 || height <= 0) return NULL;

    Texture* texture = (Texture*)calloc(1, sizeof(Texture));
    if (!texture) return NULL;
    texture->group = gl_ctx_current_group();
    
    texture->width = width;
    texture->height = height;
    texture->channels = 4;
    
    glGenTextures(1, &texture->id);
    glBindTexture(GL_TEXTURE_2D, texture->id);
    
    // Set texture parameters
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
    
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, width, height, 0, GL_RGBA, GL_UNSIGNED_BYTE, data);
    
    glBindTexture(GL_TEXTURE_2D, 0);
    
    return texture;
}

int texture_is_valid(const Texture* texture) {
    return texture && gl_ctx_group_alive(texture->group);
}

Texture* texture_create_target(int width, int height) {
    Texture* texture = texture_create(width, height, NULL);
    if (!texture) return NULL;
    texture->is_target = 1;
    if (!texture_target_fbo(texture)) {
        texture_destroy(texture);
        return NULL;
    }
    // Start fully transparent (glTexImage2D with NULL leaves it undefined)
    GLint previous = 0;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, &previous);
    glBindFramebuffer(GL_FRAMEBUFFER, texture->fbo);
    GLfloat clear_color[4];
    glGetFloatv(GL_COLOR_CLEAR_VALUE, clear_color);
    glClearColor(0, 0, 0, 0);
    glClear(GL_COLOR_BUFFER_BIT);
    glClearColor(clear_color[0], clear_color[1], clear_color[2], clear_color[3]);
    glBindFramebuffer(GL_FRAMEBUFFER, (GLuint)previous);
    return texture;
}

GLuint texture_target_fbo(Texture* texture) {
    if (!texture || !texture->is_target || !texture_is_valid(texture)) return 0;
    unsigned int ctx = gl_ctx_current_context();
    if (ctx == 0) return 0;
    if (texture->fbo && texture->fbo_context == ctx) return texture->fbo;

    // First use in this context. An FBO from another context cannot be
    // deleted from here; it is freed with that context.
    GLint previous = 0;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, &previous);
    GLuint fbo = 0;
    glGenFramebuffers(1, &fbo);
    glBindFramebuffer(GL_FRAMEBUFFER, fbo);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture->id, 0);
    GLenum status = glCheckFramebufferStatus(GL_FRAMEBUFFER);
    glBindFramebuffer(GL_FRAMEBUFFER, (GLuint)previous);
    if (status != GL_FRAMEBUFFER_COMPLETE) {
        PB_LOG_WARN("Texture", "render target framebuffer incomplete (0x%x)", status);
        glDeleteFramebuffers(1, &fbo);
        return 0;
    }
    texture->fbo = fbo;
    texture->fbo_context = ctx;
    return fbo;
}

static void with_texture_bound(Texture* texture, GLenum pname, GLint value1, GLenum pname2) {
    if (!texture_is_valid(texture) || gl_ctx_current_context() == 0) return;
    // Pending quads of this texture must be drawn with the old parameters
    if (tex_state.current_texture == texture->id) texture_renderer_flush();
    glBindTexture(GL_TEXTURE_2D, texture->id);
    glTexParameteri(GL_TEXTURE_2D, pname, value1);
    glTexParameteri(GL_TEXTURE_2D, pname2, value1);
    glBindTexture(GL_TEXTURE_2D, 0);
}

void texture_set_filter(Texture* texture, int linear) {
    with_texture_bound(texture, GL_TEXTURE_MIN_FILTER, linear ? GL_LINEAR : GL_NEAREST, GL_TEXTURE_MAG_FILTER);
}

void texture_set_wrap(Texture* texture, GLenum mode) {
    with_texture_bound(texture, GL_TEXTURE_WRAP_S, (GLint)mode, GL_TEXTURE_WRAP_T);
}

void texture_destroy(Texture* texture) {
    if (texture) {
        if (renderer_get_target() == texture) renderer_set_target(NULL);
        // If the owning context is gone, its GL objects are already freed
        if (gl_ctx_group_alive(texture->group)) {
            if (tex_state.current_texture == texture->id) {
                texture_renderer_flush();
                tex_state.current_texture = 0;
            }
            if (texture->fbo && texture->fbo_context == gl_ctx_current_context()) {
                glDeleteFramebuffers(1, &texture->fbo);
            }
            glDeleteTextures(1, &texture->id);
        }
        free(texture);
    }
}

void texture_bind(Texture* texture, unsigned int slot) {
    if (gl_ctx_current_context() == 0) return;
    glActiveTexture(GL_TEXTURE0 + slot);
    glBindTexture(GL_TEXTURE_2D, texture_is_valid(texture) ? texture->id : 0);
}

void texture_unbind(void) {
    if (gl_ctx_current_context() == 0) return;
    glBindTexture(GL_TEXTURE_2D, 0);
}

// --- Drawing Functions ---

void render_texture(Texture* texture, float x, float y, float width, float height) {
    render_texture_tinted(texture, x, y, width, height, 1.0f, 1.0f, 1.0f, 1.0f);
}

void render_texture_tinted(Texture* texture, float x, float y, float width, float height,
                           float r, float g, float b, float a) {
    if (!texture_is_valid(texture)) return;
    
    renderer_switch_batch(BATCH_TEXTURES);
    ensure_texture(texture->id);
    
    float fx = x;
    float fy = y;
    float fw = width;
    float fh = height;
    
    // UV coordinates
    float u0 = 0.0f, v0 = 0.0f;
    float u1 = 1.0f, v1 = 1.0f;
    
    // First triangle (top-left, top-right, bottom-right)
    add_texture_vertex(fx, fy, u0, v0, r, g, b, a);
    add_texture_vertex(fx + fw, fy, u1, v0, r, g, b, a);
    add_texture_vertex(fx + fw, fy + fh, u1, v1, r, g, b, a);
    
    // Second triangle (top-left, bottom-right, bottom-left)
    add_texture_vertex(fx, fy, u0, v0, r, g, b, a);
    add_texture_vertex(fx + fw, fy + fh, u1, v1, r, g, b, a);
    add_texture_vertex(fx, fy + fh, u0, v1, r, g, b, a);
}

void render_texture_rotated(Texture* texture, float x, float y, float width, float height, float angle) {
    render_texture_ex(texture, x, y, width, height, angle, 0.5f, 0.5f, 1.0f, 1.0f, 1.0f, 1.0f);
}

void render_texture_ex(Texture* texture, float x, float y, float width, float height,
                       float angle, float origin_x, float origin_y,
                       float r, float g, float b, float a) {
    if (!texture_is_valid(texture)) return;
    
    renderer_switch_batch(BATCH_TEXTURES);
    ensure_texture(texture->id);
    
    float fw = width;
    float fh = height;
    
    // Origin in local space
    float ox = fw * origin_x;
    float oy = fh * origin_y;
    
    // Rotation in radians
    float rad = angle * (3.14159265f / 180.0f);
    float cos_a = cosf(rad);
    float sin_a = sinf(rad);
    
    // Define corners relative to origin
    float corners[4][2] = {
        {-ox, -oy},           // top-left
        {fw - ox, -oy},       // top-right
        {fw - ox, fh - oy},   // bottom-right
        {-ox, fh - oy}        // bottom-left
    };
    
    // Rotate and translate corners
    float rotated[4][2];
    for (int i = 0; i < 4; i++) {
        rotated[i][0] = x + ox + (corners[i][0] * cos_a - corners[i][1] * sin_a);
        rotated[i][1] = y + oy + (corners[i][0] * sin_a + corners[i][1] * cos_a);
    }
    
    // UV coordinates
    float uvs[4][2] = {{0, 0}, {1, 0}, {1, 1}, {0, 1}};
    
    // First triangle
    add_texture_vertex(rotated[0][0], rotated[0][1], uvs[0][0], uvs[0][1], r, g, b, a);
    add_texture_vertex(rotated[1][0], rotated[1][1], uvs[1][0], uvs[1][1], r, g, b, a);
    add_texture_vertex(rotated[2][0], rotated[2][1], uvs[2][0], uvs[2][1], r, g, b, a);
    
    // Second triangle
    add_texture_vertex(rotated[0][0], rotated[0][1], uvs[0][0], uvs[0][1], r, g, b, a);
    add_texture_vertex(rotated[2][0], rotated[2][1], uvs[2][0], uvs[2][1], r, g, b, a);
    add_texture_vertex(rotated[3][0], rotated[3][1], uvs[3][0], uvs[3][1], r, g, b, a);
}

void render_texture_quad(Texture* texture, const float xy[8], const float uv[8],
                         float r, float g, float b, float a) {
    if (!texture_is_valid(texture)) return;

    renderer_switch_batch(BATCH_TEXTURES);
    ensure_texture(texture->id);

    static const int order[6] = { 0, 1, 2, 0, 2, 3 };
    for (int i = 0; i < 6; i++) {
        int k = order[i];
        add_texture_vertex(xy[k * 2], xy[k * 2 + 1], uv[k * 2], uv[k * 2 + 1], r, g, b, a);
    }
}

void render_texture_region(Texture* texture,
                           float x, float y, float width, float height,
                           float src_x, float src_y, float src_width, float src_height) {
    render_texture_region_ex(texture, x, y, width, height, 
                             src_x, src_y, src_width, src_height,
                             0.0f, 0.5f, 0.5f, 1.0f, 1.0f, 1.0f, 1.0f);
}

void render_texture_region_ex(Texture* texture,
                              float x, float y, float width, float height,
                              float src_x, float src_y, float src_width, float src_height,
                              float angle, float origin_x, float origin_y,
                              float r, float g, float b, float a) {
    if (!texture_is_valid(texture)) return;
    
    renderer_switch_batch(BATCH_TEXTURES);
    ensure_texture(texture->id);
    
    float fw = width;
    float fh = height;
    
    // Calculate UV coordinates from source rect
    float u0 = src_x / (float)texture->width;
    float v0 = src_y / (float)texture->height;
    float u1 = (src_x + src_width) / (float)texture->width;
    float v1 = (src_y + src_height) / (float)texture->height;
    
    if (angle == 0.0f) {
        // No rotation - simple quad
        float fx = x;
        float fy = y;
        
        add_texture_vertex(fx, fy, u0, v0, r, g, b, a);
        add_texture_vertex(fx + fw, fy, u1, v0, r, g, b, a);
        add_texture_vertex(fx + fw, fy + fh, u1, v1, r, g, b, a);
        
        add_texture_vertex(fx, fy, u0, v0, r, g, b, a);
        add_texture_vertex(fx + fw, fy + fh, u1, v1, r, g, b, a);
        add_texture_vertex(fx, fy + fh, u0, v1, r, g, b, a);
    } else {
        // With rotation
        float ox = fw * origin_x;
        float oy = fh * origin_y;
        
        float rad = angle * (3.14159265f / 180.0f);
        float cos_a = cosf(rad);
        float sin_a = sinf(rad);
        
        float corners[4][2] = {
            {-ox, -oy}, {fw - ox, -oy}, {fw - ox, fh - oy}, {-ox, fh - oy}
        };
        
        float rotated[4][2];
        for (int i = 0; i < 4; i++) {
            rotated[i][0] = x + ox + (corners[i][0] * cos_a - corners[i][1] * sin_a);
            rotated[i][1] = y + oy + (corners[i][0] * sin_a + corners[i][1] * cos_a);
        }
        
        float uvs[4][2] = {{u0, v0}, {u1, v0}, {u1, v1}, {u0, v1}};
        
        add_texture_vertex(rotated[0][0], rotated[0][1], uvs[0][0], uvs[0][1], r, g, b, a);
        add_texture_vertex(rotated[1][0], rotated[1][1], uvs[1][0], uvs[1][1], r, g, b, a);
        add_texture_vertex(rotated[2][0], rotated[2][1], uvs[2][0], uvs[2][1], r, g, b, a);
        
        add_texture_vertex(rotated[0][0], rotated[0][1], uvs[0][0], uvs[0][1], r, g, b, a);
        add_texture_vertex(rotated[2][0], rotated[2][1], uvs[2][0], uvs[2][1], r, g, b, a);
        add_texture_vertex(rotated[3][0], rotated[3][1], uvs[3][0], uvs[3][1], r, g, b, a);
    }
}

// Called by renderer_begin to update screen dimensions
void texture_renderer_set_screen_size(int width, int height) {
    tex_state.screen_width = width;
    tex_state.screen_height = height;
}
