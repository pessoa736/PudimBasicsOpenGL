#ifndef GL_CONTEXT_H
#define GL_CONTEXT_H

// OpenGL context / resource lifetime tracking.
//
// Every window owns one OpenGL context, identified by a non-zero context id.
// Windows created while another window is alive share objects with it
// (textures, buffers, programs), so they belong to the same "share group".
// When the last window of a group is destroyed, every GL object of the group
// is gone with it.
//
// - Resources that can be shared (textures, fonts, user shaders) remember the
//   group they were created in and only call glDelete* while that group is
//   still the current one. Otherwise their GL names are stale and are dropped.
// - Objects that are NOT shared between contexts (vertex array objects) live
//   in a GlPipeline, which keeps one set of GL objects per context.

#include <glad/glad.h>
#include <stddef.h>

#define GL_CTX_MAX_CONTEXTS 8

// Current context / group (0 when no window exists)
unsigned int gl_ctx_current_context(void);
unsigned int gl_ctx_current_group(void);
void gl_ctx_set_current(unsigned int context_id, unsigned int group_id);

// Id allocation (ids are never reused)
unsigned int gl_ctx_new_context_id(void);
unsigned int gl_ctx_new_group_id(void);

// True if objects created in `group` are still valid in the current context
int gl_ctx_group_alive(unsigned int group);

// Called by the window module while `context_id` is current and about to be
// destroyed: frees the per-context objects of every pipeline.
void gl_ctx_release_context(unsigned int context_id);

// Compile and link a program. Returns 0 on failure and writes a message to
// `err` (if not NULL).
GLuint gl_build_program(const char* vertex_src, const char* fragment_src,
                        char* err, size_t err_len);

// ---------------------------------------------------------------------------
// Pipelines: a shader + VAO + VBO, created lazily once per context.
// ---------------------------------------------------------------------------

typedef struct {
    unsigned int context;   // 0 = free slot
    GLuint vao;
    GLuint vbo;
    GLuint program;
    GLint loc_projection;
    GLint loc_texture;      // -1 if the pipeline has no sampler
    GLint loc_point_size;   // -1 if unused
} GlPipelineSlot;

typedef struct GlPipeline {
    const char* name;
    const char* vertex_src;
    const char* fragment_src;
    const char* texture_uniform;      // may be NULL
    int attrib_sizes[4];              // floats per attribute, 0 terminates
    int stride_floats;
    size_t buffer_bytes;
    void (*on_create)(void);          // optional, runs after creation (context current)

    // Runtime state
    GlPipelineSlot slots[GL_CTX_MAX_CONTEXTS];
    int registered;
    int reported;                     // creation failure already logged
    char error[1024];
} GlPipeline;

// Returns the slot for the current context, creating it on first use.
// Returns NULL if there is no current context or creation failed; in the
// latter case `pipeline->error` holds the reason.
GlPipelineSlot* gl_pipeline_acquire(GlPipeline* pipeline);

#endif // GL_CONTEXT_H
