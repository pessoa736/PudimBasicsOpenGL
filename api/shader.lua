-- pb.shader: custom GLSL shaders. See api/README.md.
return {
    name = "shader",
    summary = "Custom shader module",
    classes = {
        {
            name = "Shader",
            metatable = "PudimBasicsGl.Shader",
            instance = "shader",
            doc = "Opaque shader program handle (userdata).",
            example = [[
local shader = pb.shader.create(vert_src, frag_src)
shader:use()
shader:set_float("u_time", pb.time.get())
shader:unuse()]],
            methods = {
                {
                    name = "use",
                    summary = "Draw primitives and textures with this shader until `unuse()`",
                    summary_pt = "Desenha primitivas e texturas com este shader até `unuse()`",
                    doc = "Draw primitives and textures with this shader until `unuse()` (flushes pending batches). Primitives: `0: vec2 aPos`, `1: vec4 aColor`; textures: `0: vec2 aPos`, `1: vec2 aTexCoord`, `2: vec4 aColor`. `projection`, `pointSize` and `textureSampler` uniforms are filled in when declared.",
                },
                {
                    name = "unuse",
                    summary = "Return to the built-in shaders",
                    summary_pt = "Volta aos shaders internos",
                    doc = "Return to the built-in shaders (flushes pending batches)",
                },
                {
                    name = "set_int",
                    summary = "Set an integer uniform",
                    summary_pt = "Define um uniform inteiro",
                    doc = "Set an `int` uniform",
                    params = {
                        { "name", "string" },
                        { "value", "integer" },
                    },
                },
                {
                    name = "set_float",
                    summary = "Set a float uniform",
                    summary_pt = "Define um uniform float",
                    doc = "Set a `float` uniform",
                    params = {
                        { "name", "string" },
                        { "value", "number" },
                    },
                },
                {
                    name = "set_vec2",
                    summary = "Set a vec2 uniform",
                    summary_pt = "Define um uniform vec2",
                    doc = "Set a `vec2` uniform",
                    params = {
                        { "name", "string" },
                        { "x", "number" },
                        { "y", "number" },
                    },
                },
                {
                    name = "set_vec3",
                    summary = "Set a vec3 uniform",
                    summary_pt = "Define um uniform vec3",
                    doc = "Set a `vec3` uniform",
                    params = {
                        { "name", "string" },
                        { "x", "number" },
                        { "y", "number" },
                        { "z", "number" },
                    },
                },
                {
                    name = "set_vec4",
                    summary = "Set a vec4 uniform",
                    summary_pt = "Define um uniform vec4",
                    doc = "Set a `vec4` uniform",
                    params = {
                        { "name", "string" },
                        { "x", "number" },
                        { "y", "number" },
                        { "z", "number" },
                        { "w", "number" },
                    },
                },
                {
                    name = "set_mat4",
                    summary = "Set a mat4 uniform (16 floats, column-major)",
                    summary_pt = "Define um uniform mat4 (16 floats, column-major)",
                    doc = "Set a `mat4` uniform (16 floats, column-major)",
                    params = {
                        { "name", "string" },
                        { "matrix", "number[]" },
                    },
                },
                {
                    name = "get_id",
                    summary = "Get the OpenGL program ID",
                    summary_pt = "Retorna o ID do programa OpenGL",
                    doc = "Get the OpenGL program ID",
                    returns = {
                        { "integer" },
                    },
                },
                {
                    name = "is_valid",
                    summary = "Check if the shader compiled successfully",
                    summary_pt = "Verifica se o shader compilou com sucesso",
                    doc = "`false` after destroy() or once every window it could be used in is gone",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "reload",
                    summary_pt = "Recompila a partir dos arquivos (só para `shader.load`); se der erro, mantém o programa antigo",
                    doc = "Rebuild a shader made with `shader.load` from its files. On a compile error the old program stays in use",
                    returns = {
                        { "true|nil" },
                        { "string?" },
                    },
                },
                {
                    name = "reload_if_changed",
                    summary_pt = "`true` se os arquivos mudaram e recompilou, `false` se nada mudou, `nil, erro` se a edição não compila",
                    doc = "`true` if its files changed and it was rebuilt, `false` if unchanged, `nil, err` if the edit does not compile (reported once per change)",
                    returns = {
                        { "boolean|nil" },
                        { "string?" },
                    },
                },
                {
                    name = "destroy",
                    summary = "Free shader GPU resources",
                    summary_pt = "Libera recursos GPU do shader",
                    doc = "Destroy the shader and free GPU resources",
                },
            },
        },
    },
    functions = {
        {
            name = "create",
            summary = "Compile a shader from GLSL source strings, returns Shader",
            summary_pt = "Compila shader de strings GLSL, retorna Shader",
            doc = [[
Create a shader program from **GLSL source strings**.

Returns `nil, error_string` on compilation or linking failure; the error
includes the GLSL compiler/linker log (e.g.
`"fragment shader compilation failed: 0:3(1): error: ..."`).
Requires a window (OpenGL context).]],
            params = {
                { "vertex_src", "string", "GLSL vertex shader source code" },
                { "fragment_src", "string", "GLSL fragment shader source code" },
            },
            returns = {
                { "Shader?", "shader", "The compiled shader program, or `nil` on failure" },
                { "string?", "error", "Error message if compilation/linking failed" },
            },
            example = [[
local shader, err = pb.shader.create(vertex_src, fragment_src)
if not shader then print("Shader error: " .. err) end]],
        },
        {
            name = "load",
            summary = "Load and compile shader from files, returns Shader (supports `shader:reload()` and `shader:reload_if_changed()`)",
            summary_pt = "Carrega e compila shader de arquivos, retorna Shader (aceita `shader:reload()` e `shader:reload_if_changed()`)",
            doc = "Load a shader program from **files** on disk.",
            params = {
                { "vertex_path", "string", "Path to the vertex shader file" },
                { "fragment_path", "string", "Path to the fragment shader file" },
            },
            returns = {
                { "Shader?", "shader", "The compiled shader program, or `nil` on failure" },
                { "string?", "error", "Error message if loading/compilation failed" },
            },
            example = "local shader = pb.shader.load(\"shaders/vert.glsl\", \"shaders/frag.glsl\")",
        },
        {
            name = "unuse",
            summary = "Return to the built-in shaders",
            summary_pt = "Volta aos shaders internos",
            doc = [[
Deactivate the custom shader and return to the **built-in shaders**
(pending batches are drawn with the custom shader first).]],
        },
    },
}
