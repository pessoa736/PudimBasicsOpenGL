#include "../util/fs.h"
#include "shader.h"
#include "gl_context.h"
#include "renderer.h"
#include "texture.h"
#include "text.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// mtime + size: a change is caught even where mtime only has 1 s resolution
static long long file_sig(const char* path) {
    long long mtime = 0, size = 0;
    if (!pb_file_signature(path, &mtime, &size)) return -1;
    return mtime * 1000003LL + size;
}

static char* dup_str(const char* s) {
    size_t n = strlen(s) + 1;
    char* d = (char*)malloc(n);
    if (d) memcpy(d, s, n);
    return d;
}

// Read entire file into a malloc'd string (caller frees)
static char* read_file_to_string(const char* filepath, char* err, size_t err_len) {
    FILE* f = fopen(filepath, "rb");
    if (!f) {
        if (err && err_len) snprintf(err, err_len, "could not open shader file: %s", filepath);
        return NULL;
    }

    fseek(f, 0, SEEK_END);
    long len = ftell(f);
    fseek(f, 0, SEEK_SET);

    if (len < 0) {
        fclose(f);
        if (err && err_len) snprintf(err, err_len, "could not read shader file: %s", filepath);
        return NULL;
    }

    char* buf = (char*)malloc((size_t)len + 1);
    if (!buf) {
        fclose(f);
        if (err && err_len) snprintf(err, err_len, "out of memory reading %s", filepath);
        return NULL;
    }

    size_t read = fread(buf, 1, (size_t)len, f);
    buf[read] = '\0';
    fclose(f);

    return buf;
}

Shader* shader_create(const char* vertex_src, const char* fragment_src, char* err, size_t err_len) {
    if (err && err_len) err[0] = '\0';
    if (gl_ctx_current_context() == 0) {
        if (err && err_len) snprintf(err, err_len, "no OpenGL context (create a window first)");
        return NULL;
    }

    GLuint program = gl_build_program(vertex_src, fragment_src, err, err_len);
    if (!program) return NULL;

    Shader* shader = (Shader*)calloc(1, sizeof(Shader));
    if (!shader) {
        glDeleteProgram(program);
        if (err && err_len) snprintf(err, err_len, "out of memory");
        return NULL;
    }

    shader->program = program;
    shader->valid = 1;
    shader->group = gl_ctx_current_group();

    return shader;
}

Shader* shader_load(const char* vertex_path, const char* fragment_path, char* err, size_t err_len) {
    char* vs_src = read_file_to_string(vertex_path, err, err_len);
    if (!vs_src) return NULL;

    char* fs_src = read_file_to_string(fragment_path, err, err_len);
    if (!fs_src) {
        free(vs_src);
        return NULL;
    }

    Shader* shader = shader_create(vs_src, fs_src, err, err_len);

    free(vs_src);
    free(fs_src);

    if (shader) {
        shader->vertex_path = dup_str(vertex_path);
        shader->fragment_path = dup_str(fragment_path);
        shader->vertex_mtime = file_sig(vertex_path);
        shader->fragment_mtime = file_sig(fragment_path);
    }
    return shader;
}

int shader_reload(Shader* shader, char* err, size_t err_len) {
    if (err && err_len) err[0] = '\0';
    if (!shader || !shader->vertex_path || !shader->fragment_path) {
        if (err && err_len) snprintf(err, err_len, "shader was not loaded from files");
        return 0;
    }
    if (gl_ctx_current_context() == 0) {
        if (err && err_len) snprintf(err, err_len, "no OpenGL context (create a window first)");
        return 0;
    }
    shader->vertex_mtime = file_sig(shader->vertex_path);
    shader->fragment_mtime = file_sig(shader->fragment_path);

    char* vs_src = read_file_to_string(shader->vertex_path, err, err_len);
    if (!vs_src) return 0;
    char* fs_src = read_file_to_string(shader->fragment_path, err, err_len);
    if (!fs_src) {
        free(vs_src);
        return 0;
    }
    GLuint program = gl_build_program(vs_src, fs_src, err, err_len);
    free(vs_src);
    free(fs_src);
    if (!program) return 0;

    int active = shader_get_active() == shader;
    if (active) {
        renderer_flush();
        texture_renderer_flush();
        text_renderer_flush();
    }
    if (shader->valid && gl_ctx_group_alive(shader->group)) glDeleteProgram(shader->program);
    shader->program = program;
    shader->valid = 1;
    shader->group = gl_ctx_current_group();
    if (active) glUseProgram(program);
    return 1;
}

int shader_reload_if_changed(Shader* shader, char* err, size_t err_len) {
    if (err && err_len) err[0] = '\0';
    if (!shader || !shader->vertex_path) return 0;
    if (file_sig(shader->vertex_path) == shader->vertex_mtime &&
        file_sig(shader->fragment_path) == shader->fragment_mtime) return 0;
    return shader_reload(shader, err, err_len) ? 1 : -1;
}

int shader_is_valid(const Shader* shader) {
    return shader && shader->valid && gl_ctx_group_alive(shader->group);
}

// Custom shader that replaces the built-in primitive/texture shaders while
// active (between shader:use() and shader:unuse()).
static Shader* g_active = NULL;

// Draw what was batched so far with the program that was active for it
static void flush_all_batches(void) {
    renderer_flush();
    texture_renderer_flush();
    text_renderer_flush();
}

Shader* shader_get_active(void) {
    return shader_is_valid(g_active) ? g_active : NULL;
}

void shader_destroy(Shader* shader) {
    if (!shader) return;
    if (g_active == shader) {
        if (gl_ctx_current_context() != 0) flush_all_batches();
        g_active = NULL;
    }
    // If the owning context is gone, the program is already freed
    if (shader->valid && gl_ctx_group_alive(shader->group)) {
        glDeleteProgram(shader->program);
    }
    shader->program = 0;
    shader->valid = 0;
    free(shader->vertex_path);
    free(shader->fragment_path);
    free(shader);
}

void shader_use(Shader* shader) {
    if (!shader_is_valid(shader)) return;
    if (g_active != shader) {
        flush_all_batches();
        g_active = shader;
    }
    glUseProgram(shader->program);  // so set_* uniform calls target it
}

void shader_unuse(void) {
    if (gl_ctx_current_context() == 0) {
        g_active = NULL;
        return;
    }
    if (g_active) {
        flush_all_batches();
        g_active = NULL;
    }
    glUseProgram(0);
}

int shader_get_uniform_location(Shader* shader, const char* name) {
    if (!shader_is_valid(shader) || !name) return -1;
    return glGetUniformLocation(shader->program, name);
}

// glUniform* writes to the bound program: bind this shader's program first,
// so setters work whatever the renderers left bound.
static GLint locate_and_bind(Shader* shader, const char* name) {
    GLint loc = shader_get_uniform_location(shader, name);
    if (loc >= 0) glUseProgram(shader->program);
    return loc;
}

void shader_set_int(Shader* shader, const char* name, int value) {
    GLint loc = locate_and_bind(shader, name);
    if (loc >= 0) glUniform1i(loc, value);
}

void shader_set_float(Shader* shader, const char* name, float value) {
    GLint loc = locate_and_bind(shader, name);
    if (loc >= 0) glUniform1f(loc, value);
}

void shader_set_vec2(Shader* shader, const char* name, float x, float y) {
    GLint loc = locate_and_bind(shader, name);
    if (loc >= 0) glUniform2f(loc, x, y);
}

void shader_set_vec3(Shader* shader, const char* name, float x, float y, float z) {
    GLint loc = locate_and_bind(shader, name);
    if (loc >= 0) glUniform3f(loc, x, y, z);
}

void shader_set_vec4(Shader* shader, const char* name, float x, float y, float z, float w) {
    GLint loc = locate_and_bind(shader, name);
    if (loc >= 0) glUniform4f(loc, x, y, z, w);
}

void shader_set_mat4(Shader* shader, const char* name, const float* matrix) {
    GLint loc = locate_and_bind(shader, name);
    if (loc >= 0) glUniformMatrix4fv(loc, 1, GL_FALSE, matrix);
}
