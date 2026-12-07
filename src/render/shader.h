#ifndef SHADER_H
#define SHADER_H

#include <glad/glad.h>
#include <stddef.h>

typedef struct {
    GLuint program;
    int valid;           // 1 if shader compiled/linked successfully
    unsigned int group;  // GL share group the program belongs to
    // Set by shader_load (NULL for shader_create): used for hot reload
    char* vertex_path;
    char* fragment_path;
    long long vertex_mtime, fragment_mtime;  // file signatures (mtime + size)
} Shader;

// Create shader program from vertex and fragment source strings.
// On failure returns NULL and writes the compiler/linker log to `err`.
Shader* shader_create(const char* vertex_src, const char* fragment_src, char* err, size_t err_len);

// Load shader program from vertex and fragment source files
Shader* shader_load(const char* vertex_path, const char* fragment_path, char* err, size_t err_len);

// Re-read the files of a shader made with shader_load and rebuild it. On a
// compile error the old program stays in use and 0 is returned (with the log
// in err).
int shader_reload(Shader* shader, char* err, size_t err_len);

// Reload only if a source file changed since the last (re)load.
// Returns 1 = reloaded, 0 = unchanged, -1 = changed but failed (err set; the
// old program is kept, and the same error is not reported again until the
// files change once more).
int shader_reload_if_changed(Shader* shader, char* err, size_t err_len);

// Destroy shader and free resources
void shader_destroy(Shader* shader);

// True if the program compiled and its OpenGL context is still alive
int shader_is_valid(const Shader* shader);

// Activate a custom shader: until shader_unuse(), primitives and textures are
// drawn with it instead of the built-in shaders (text keeps the built-in one).
// Pending batches are flushed first. Vertex layout the shader must accept:
//   primitives: location 0 = vec2 aPos, location 1 = vec4 aColor
//   textures:   location 0 = vec2 aPos, location 1 = vec2 aTexCoord, location 2 = vec4 aColor
// Uniforms filled in automatically when declared: mat4 projection,
// float pointSize (primitives), sampler2D textureSampler (textures, unit 0).
void shader_use(Shader* shader);

// Return to the built-in shaders (flushes pending batches first)
void shader_unuse(void);

// The active custom shader, or NULL
Shader* shader_get_active(void);

// Get uniform location (returns -1 if not found)
int shader_get_uniform_location(Shader* shader, const char* name);

// Set uniform values
void shader_set_int(Shader* shader, const char* name, int value);
void shader_set_float(Shader* shader, const char* name, float value);
void shader_set_vec2(Shader* shader, const char* name, float x, float y);
void shader_set_vec3(Shader* shader, const char* name, float x, float y, float z);
void shader_set_vec4(Shader* shader, const char* name, float x, float y, float z, float w);
void shader_set_mat4(Shader* shader, const char* name, const float* matrix);

#endif // SHADER_H
