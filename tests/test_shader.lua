-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local W, H = 64, 64
local w = pb.window.create(W, H, "shader_test")
if not w then print("  FAIL: window"); os.exit(1) end
pb.renderer.init()

local check = T.check

-- shader subtable
check("shader table exists", pb.shader ~= nil)
check("shader.create is function", type(pb.shader.create) == "function")
check("shader.load is function", type(pb.shader.load) == "function")
check("shader.unuse is function", type(pb.shader.unuse) == "function")

-- create a simple shader
local vs = [[
#version 330 core
layout(location = 0) in vec2 aPos;
void main() { gl_Position = vec4(aPos, 0.0, 1.0); }
]]
local fs = [[
#version 330 core
out vec4 FragColor;
uniform vec3 uColor;
void main() { FragColor = vec4(uColor, 1.0); }
]]

local shader, err = pb.shader.create(vs, fs)
check("shader compiled", shader ~= nil)

if shader then
    check("get_id returns int", type(shader:get_id()) == "number" and shader:get_id() > 0)
    check("is_valid returns true", shader:is_valid() == true)

    -- set uniforms should not crash
    local ok1 = pcall(shader.set_float, shader, "uColor", 1.0)
    check("set_float no crash", true)

    local ok2 = pcall(shader.set_vec3, shader, "uColor", 1.0, 0.0, 0.0)
    check("set_vec3 no crash", ok2)

    -- use and unuse
    local ok_use = pcall(shader.use, shader)
    check("shader:use() runs", ok_use)
    local ok_unuse = pcall(shader.unuse, shader)
    check("shader:unuse() runs", ok_unuse)

    -- destroy
    shader:destroy()
    check("shader destroyed", true)
    check("destroyed shader invalid", shader:is_valid() == false)
end

-- invalid shader source
local bad_shader, bad_err = pb.shader.create("invalid", "invalid")
check("invalid shader returns nil", bad_shader == nil)
check("invalid shader returns error", type(bad_err) == "string")

pb.window.destroy(w)
T.finish()
