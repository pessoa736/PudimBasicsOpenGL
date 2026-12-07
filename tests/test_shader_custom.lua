-- shader:use() replaces the built-in shader for primitives and textures
-- until shader:unuse(); geometry batched before use() keeps the old shader.
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local win = T.window(pb, 64, 64, "shader_custom")
local FW, FH = pb.window.get_framebuffer_size(win)

-- Primitive layout: aPos + aColor. Outputs uTint instead of the vertex color.
local prim = assert(pb.shader.create([[
#version 330 core
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec4 aColor;
uniform mat4 projection;
void main() { gl_Position = projection * vec4(aPos, 0.0, 1.0); }
]], [[
#version 330 core
uniform vec3 uTint;
out vec4 FragColor;
void main() { FragColor = vec4(uTint, 1.0); }
]]))

-- Texture layout: aPos + aTexCoord + aColor. Swaps red and green.
local texsh = assert(pb.shader.create([[
#version 330 core
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aTexCoord;
layout(location = 2) in vec4 aColor;
uniform mat4 projection;
out vec2 uv;
void main() { uv = aTexCoord; gl_Position = projection * vec4(aPos, 0.0, 1.0); }
]], [[
#version 330 core
in vec2 uv;
uniform sampler2D textureSampler;
out vec4 FragColor;
void main() { vec4 c = texture(textureSampler, uv); FragColor = vec4(c.g, c.r, c.b, c.a); }
]]))

local function begin()
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(FW, FH)
end

local function px(name, x, y, rgb)
    T.check_pixel(name, pb, x, y, FH, rgb)
end

-- Custom shader applies to primitives, with projection filled in
begin()
prim:use()
prim:set_vec3("uTint", 1, 0, 1)
pb.renderer.rect_filled(0, 0, FW / 2, FH, 1, 0, 0, 1)   -- red, drawn magenta
prim:unuse()
pb.renderer.rect_filled(FW / 2, 0, FW / 2, FH, 1, 0, 0, 1)  -- red, built-in
pb.renderer.finish()
px("primitive drawn with the custom shader", FW // 4, FH // 2, { 255, 0, 255 })
px("primitive after unuse uses the built-in shader", FW * 3 // 4, FH // 2, { 255, 0, 0 })

-- Geometry batched before use() keeps the built-in shader
begin()
pb.renderer.rect_filled(0, 0, FW / 2, FH, 0, 0, 1, 1)   -- blue, built-in
prim:use()
prim:set_vec3("uTint", 0, 1, 0)
pb.renderer.rect_filled(FW / 2, 0, FW / 2, FH, 0, 0, 1, 1)  -- drawn green
pb.renderer.finish()
prim:unuse()
px("geometry before use() is not affected", FW // 4, FH // 2, { 0, 0, 255 })
px("geometry after use() is affected", FW * 3 // 4, FH // 2, { 0, 255, 0 })

-- Uniforms can be changed between draws (set_* flushes nothing but binds)
begin()
prim:use()
prim:set_vec3("uTint", 1, 1, 0)
pb.renderer.rect_filled(0, 0, FW, FH, 1, 1, 1, 1)
pb.renderer.finish()
prim:unuse()
px("uniform set after a text/texture flush still applies", FW // 2, FH // 2, { 255, 255, 0 })

-- Custom shader applies to textures, sampler filled in
local tex = pb.texture.create(1, 1, { 255, 0, 0, 255 })
begin()
texsh:use()
tex:draw(0, 0, FW, FH)
pb.renderer.finish()
texsh:unuse()
px("texture drawn with the custom shader (red -> green)", FW // 2, FH // 2, { 0, 255, 0 })

begin()
tex:draw(0, 0, FW, FH)
pb.renderer.finish()
px("texture after unuse uses the built-in shader", FW // 2, FH // 2, { 255, 0, 0 })

-- Destroying the active shader falls back to the built-in one
begin()
prim:use()
prim:set_vec3("uTint", 0, 0, 1)
prim:destroy()
local ok = pcall(function()
    pb.renderer.rect_filled(0, 0, FW, FH, 1, 1, 1, 1)
    pb.renderer.finish()
end)
T.check("drawing after destroying the active shader does not crash", ok)
px("destroyed active shader falls back to the built-in shader", FW // 2, FH // 2, { 255, 255, 255 })

tex:destroy()
texsh:destroy()
pb.window.destroy(win)
T.finish()
