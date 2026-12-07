-- Calls made before any window exists must fail gracefully (no crash).
-- Runs without a display, so it is part of the headless (PB_TEST_NO_WINDOW) suite.
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

local function no_crash(name, fn, ...)
    local ok, err = pcall(fn, ...)
    T.check(name, ok, err)
end

-- Module layout
for _, m in ipairs({ "window", "renderer", "texture", "input", "audio", "time",
                     "text", "camera", "shader", "math", "studio", "ui" }) do
    T.check("pb." .. m .. " exists", type(pb[m]) == "table")
end

-- Resource creation reports an error instead of crashing
local ok, err = pb.renderer.init()
T.check("renderer.init without window returns nil", ok == nil)
T.check("renderer.init error mentions window", type(err) == "string" and err:find("window") ~= nil, err)

local tex, terr = pb.texture.create(2, 2)
T.check("texture.create without window returns nil", tex == nil)
T.check("texture.create error is a string", type(terr) == "string", terr)

local sh, serr = pb.shader.create("void main(){}", "void main(){}")
T.check("shader.create without window returns nil", sh == nil)
T.check("shader.create error mentions window", type(serr) == "string" and serr:find("window") ~= nil, serr)

-- Drawing and state calls are no-ops
no_crash("renderer.clear", pb.renderer.clear, 0, 0, 0, 1)
no_crash("renderer.set_clear_color", pb.renderer.set_clear_color, 0, 0, 0, 1)
no_crash("renderer.set_viewport", pb.renderer.set_viewport, 0, 0, 10, 10)
no_crash("renderer.enable_blend", pb.renderer.enable_blend, true)
no_crash("renderer.enable_depth_test", pb.renderer.enable_depth_test, false)
no_crash("renderer.begin", pb.renderer.begin, 100, 100)
no_crash("renderer.rect_filled", pb.renderer.rect_filled, 0, 0, 10, 10, 1, 1, 1, 1)
no_crash("renderer.line (thick)", function()
    pb.renderer.set_line_width(4)
    pb.renderer.line(0, 0, 10, 10, 1, 1, 1, 1)
    pb.renderer.set_line_width(1)
end)
no_crash("renderer.flush", pb.renderer.flush)
no_crash("renderer.finish", pb.renderer.finish)
no_crash("renderer.begin_ui / end_ui", function()
    pb.renderer.begin_ui(100, 100)
    pb.renderer.end_ui()
end)
no_crash("texture.flush", pb.texture.flush)
no_crash("text.flush", pb.text.flush)
no_crash("shader.unuse", pb.shader.unuse)
no_crash("window.poll_events", pb.window.poll_events)

local info = pb.renderer.get_info()
T.check("get_info without window returns a table", type(info) == "table")

local r, g, b, a = pb.renderer.read_pixel(0, 0, 10)
T.check("read_pixel without window returns zeros", r == 0 and g == 0 and b == 0 and a == 0)

T.check("is_key_pressed without window is false", pb.input.is_key_pressed(pb.input.KEY_SPACE) == false)

T.finish()
