#include "gl_context.h"
#include "../util/log.h"
#include <stdio.h>
#include <string.h>

static unsigned int g_current_context = 0;
static unsigned int g_current_group = 0;
static unsigned int g_next_context_id = 1;
static unsigned int g_next_group_id = 1;

#define MAX_PIPELINES 8
static GlPipeline* g_pipelines[MAX_PIPELINES];
static int g_pipeline_count = 0;

unsigned int gl_ctx_current_context(void) { return g_current_context; }
unsigned int gl_ctx_current_group(void) { return g_current_group; }

void gl_ctx_set_current(unsigned int context_id, unsigned int group_id) {
    g_current_context = context_id;
    g_current_group = context_id ? group_id : 0;
}

unsigned int gl_ctx_new_context_id(void) { return g_next_context_id++; }
unsigned int gl_ctx_new_group_id(void) { return g_next_group_id++; }

int gl_ctx_group_alive(unsigned int group) {
    return group != 0 && g_current_context != 0 && group == g_current_group;
}

// ---------------------------------------------------------------------------
// Program building
// ---------------------------------------------------------------------------

static GLuint compile_stage(GLenum type, const char* src, char* err, size_t err_len) {
    GLuint shader = glCreateShader(type);
    glShaderSource(shader, 1, &src, NULL);
    glCompileShader(shader);

    GLint ok = 0;
    glGetShaderiv(shader, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[1024] = {0};
        glGetShaderInfoLog(shader, sizeof(log), NULL, log);
        if (err && err_len) {
            snprintf(err, err_len, "%s shader compilation failed: %s",
                     type == GL_VERTEX_SHADER ? "vertex" : "fragment", log);
        }
        glDeleteShader(shader);
        return 0;
    }
    return shader;
}

GLuint gl_build_program(const char* vertex_src, const char* fragment_src,
                        char* err, size_t err_len) {
    if (err && err_len) err[0] = '\0';
    if (!vertex_src || !fragment_src) {
        if (err && err_len) snprintf(err, err_len, "missing shader source");
        return 0;
    }

    GLuint vs = compile_stage(GL_VERTEX_SHADER, vertex_src, err, err_len);
    if (!vs) return 0;
    GLuint fs = compile_stage(GL_FRAGMENT_SHADER, fragment_src, err, err_len);
    if (!fs) {
        glDeleteShader(vs);
        return 0;
    }

    GLuint program = glCreateProgram();
    glAttachShader(program, vs);
    glAttachShader(program, fs);
    glLinkProgram(program);
    glDeleteShader(vs);
    glDeleteShader(fs);

    GLint ok = 0;
    glGetProgramiv(program, GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[1024] = {0};
        glGetProgramInfoLog(program, sizeof(log), NULL, log);
        if (err && err_len) snprintf(err, err_len, "shader link failed: %s", log);
        glDeleteProgram(program);
        return 0;
    }
    return program;
}

// ---------------------------------------------------------------------------
// Pipelines
// ---------------------------------------------------------------------------

static void register_pipeline(GlPipeline* p) {
    if (p->registered) return;
    if (g_pipeline_count < MAX_PIPELINES) {
        g_pipelines[g_pipeline_count++] = p;
    }
    p->registered = 1;
}

static int create_slot(GlPipeline* p, GlPipelineSlot* slot) {
    char err[sizeof(p->error) - 64];
    GLuint program = gl_build_program(p->vertex_src, p->fragment_src, err, sizeof(err));
    if (!program) {
        snprintf(p->error, sizeof(p->error), "[%.32s] %s", p->name, err);
        if (!p->reported) {
            PB_LOG_ERROR(p->name, "built-in shader failed: %s", err);
            p->reported = 1;
        }
        return 0;
    }

    memset(slot, 0, sizeof(*slot));
    slot->program = program;
    slot->loc_projection = glGetUniformLocation(program, "projection");
    slot->loc_texture = p->texture_uniform ? glGetUniformLocation(program, p->texture_uniform) : -1;
    slot->loc_point_size = glGetUniformLocation(program, "pointSize");

    glGenVertexArrays(1, &slot->vao);
    glGenBuffers(1, &slot->vbo);
    glBindVertexArray(slot->vao);
    glBindBuffer(GL_ARRAY_BUFFER, slot->vbo);
    glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)p->buffer_bytes, NULL, GL_DYNAMIC_DRAW);

    int offset = 0;
    for (int i = 0; i < 4 && p->attrib_sizes[i] > 0; i++) {
        glVertexAttribPointer((GLuint)i, p->attrib_sizes[i], GL_FLOAT, GL_FALSE,
                              p->stride_floats * (GLsizei)sizeof(float),
                              (void*)(offset * sizeof(float)));
        glEnableVertexAttribArray((GLuint)i);
        offset += p->attrib_sizes[i];
    }

    glBindBuffer(GL_ARRAY_BUFFER, 0);
    glBindVertexArray(0);

    slot->context = g_current_context;
    p->error[0] = '\0';

    if (p->on_create) p->on_create();
    return 1;
}

GlPipelineSlot* gl_pipeline_acquire(GlPipeline* p) {
    if (g_current_context == 0) {
        snprintf(p->error, sizeof(p->error), "[%s] no OpenGL context (create a window first)", p->name);
        return NULL;
    }
    register_pipeline(p);

    GlPipelineSlot* free_slot = NULL;
    for (int i = 0; i < GL_CTX_MAX_CONTEXTS; i++) {
        if (p->slots[i].context == g_current_context) return &p->slots[i];
        if (!free_slot && p->slots[i].context == 0) free_slot = &p->slots[i];
    }
    if (!free_slot) {
        snprintf(p->error, sizeof(p->error), "[%s] too many simultaneous OpenGL contexts (max %d)",
                 p->name, GL_CTX_MAX_CONTEXTS);
        return NULL;
    }
    return create_slot(p, free_slot) ? free_slot : NULL;
}

void gl_ctx_release_context(unsigned int context_id) {
    if (context_id == 0) return;
    for (int i = 0; i < g_pipeline_count; i++) {
        GlPipeline* p = g_pipelines[i];
        for (int s = 0; s < GL_CTX_MAX_CONTEXTS; s++) {
            GlPipelineSlot* slot = &p->slots[s];
            if (slot->context != context_id) continue;
            // The context being released is current, so deleting is safe.
            glDeleteVertexArrays(1, &slot->vao);
            glDeleteBuffers(1, &slot->vbo);
            glDeleteProgram(slot->program);
            memset(slot, 0, sizeof(*slot));
        }
    }
}
