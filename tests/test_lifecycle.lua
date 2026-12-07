-- Window / OpenGL context lifecycle:
--   * windows can be destroyed and recreated
--   * several windows can exist at once and share textures
--   * resources outliving their context become invalid instead of crashing
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local W, H = 64, 64

local function load_font(size)
    return T.load_font(pb, size)
end

-- Draw a filled rect on the current window and read its center back
local function rect_roundtrip(win, color)
    local fw, fh = pb.window.get_framebuffer_size(win)
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(fw, fh)
    pb.renderer.rect_filled(0, 0, fw, fh, color[1] / 255, color[2] / 255, color[3] / 255, 1)
    pb.renderer.finish()
    local r, g, b = pb.renderer.read_pixel(fw // 2, fh // 2, fh)
    return T.near(r, color[1]) and T.near(g, color[2]) and T.near(b, color[3]),
        string.format("%d,%d,%d", r, g, b)
end

local function texture_roundtrip(win, tex)
    local fw, fh = pb.window.get_framebuffer_size(win)
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(fw, fh)
    tex:draw(0, 0, fw, fh)
    pb.renderer.finish()
    return pb.renderer.read_pixel(fw // 2, fh // 2, fh)
end

-- ── 1. First window: create resources ──────────────────────────────────────
local w1 = T.window(pb, W, H, "lifecycle 1")
T.check("w1 is current", pb.window.is_current(w1))
T.check("renderer.init returns true", pb.renderer.init() == true)

local t1 = pb.texture.create(1, 1, { 255, 0, 0, 255 })
T.check("t1 created", t1 ~= nil)
T.check("t1 valid", t1:is_valid())

local s1 = pb.shader.create(
    "#version 330 core\nlayout(location=0) in vec2 p; void main(){ gl_Position = vec4(p,0,1); }",
    "#version 330 core\nout vec4 c; void main(){ c = vec4(1); }")
T.check("s1 created", s1 ~= nil)

local font = load_font(24)

-- ── 2. Destroy it: resources become invalid, calls stay safe ───────────────
pb.window.destroy(w1)
T.check("t1 invalid after its window is destroyed", not t1:is_valid())
T.check("s1 invalid after its window is destroyed", not s1:is_valid())

local ok = pcall(function()
    t1:draw(0, 0, 10, 10)
    pb.texture.flush()
    s1:use()
    s1:set_float("x", 1)
    pb.renderer.rect_filled(0, 0, 1, 1, 1, 1, 1)
    pb.renderer.flush()
end)
T.check("using stale resources does not crash", ok)

local ok_destroy_twice = pcall(pb.window.destroy, w1)
T.check("destroying a window twice is safe", ok_destroy_twice)
local ok_dead = pcall(pb.window.get_size, w1)
T.check("methods on a destroyed window raise an error", not ok_dead)

-- ── 3. Recreate: GLFW re-initializes, built-in renderers are rebuilt ───────
local w2 = T.window(pb, W, H, "lifecycle 2")
T.check("renderer.init after recreate returns true", pb.renderer.init() == true)
local okr, got = rect_roundtrip(w2, { 0, 255, 0 })
T.check("primitives render after recreate", okr, got)

local t2 = pb.texture.create(1, 1, { 0, 0, 255, 255 })
local r, g, b = texture_roundtrip(w2, t2)
T.check("new texture renders after recreate", T.near(r, 0) and T.near(g, 0) and T.near(b, 255),
    string.format("%d,%d,%d", r, g, b))

if font then
    -- The font was created in w1: its atlas must be rebuilt transparently
    local fw, fh = pb.window.get_framebuffer_size(w2)
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(fw, fh)
    local ok_text = pcall(font.draw, font, "MMMM", 0, 0, 1, 1, 1, 1)
    pb.renderer.finish()
    local lit = 0
    for y = 2, math.min(fh - 1, 30), 2 do
        for x = 2, math.min(fw - 1, 60), 2 do
            local pr = pb.renderer.read_pixel(x, y, fh)
            if pr > 128 then lit = lit + 1 end
        end
    end
    T.check("font from a destroyed window still draws", ok_text and lit > 0, "lit=" .. lit)
else
    print("  SKIP: no system font found")
end

-- ── 4. Two windows at once: shared textures, make_current ─────────────────
local w3 = T.window(pb, W, H, "lifecycle 3")
T.check("new window becomes current", pb.window.is_current(w3) and not pb.window.is_current(w2))
T.check("t2 still valid while w3 exists (shared)", t2:is_valid())
r, g, b = texture_roundtrip(w3, t2)
T.check("texture from w2 draws in w3", T.near(b, 255) and T.near(r, 0), string.format("%d,%d,%d", r, g, b))
okr, got = rect_roundtrip(w3, { 255, 255, 0 })
T.check("primitives render in w3", okr, got)

for i = 1, 5 do  -- switching back and forth keeps working
    pb.window.make_current(w2)
    okr = rect_roundtrip(w2, { 255, 0, 255 })
    pb.window.make_current(w3)
    okr = okr and rect_roundtrip(w3, { 0, 255, 255 })
    if not okr then break end
end
T.check("alternating between windows renders correctly", okr)

-- ── 5. Destroy the current window: falls back to the other one ─────────────
pb.window.destroy(w3)
T.check("w2 becomes current again", pb.window.is_current(w2))
T.check("t2 still valid after w3 destroyed", t2:is_valid())
okr, got = rect_roundtrip(w2, { 255, 128, 0 })
T.check("w2 still renders after w3 destroyed", okr, got)

-- ── 6. Destroy everything, then start again ────────────────────────────────
pb.window.destroy(w2)
T.check("t2 invalid when the last window is gone", not t2:is_valid())
collectgarbage()
collectgarbage()
T.check("garbage collecting stale resources does not crash", true)

local w4 = T.window(pb, W, H, "lifecycle 4")
okr, got = rect_roundtrip(w4, { 255, 255, 255 })
T.check("rendering works after all windows were destroyed", okr, got)

-- Shader compile errors carry the compiler log
local bad, err = pb.shader.create("#version 330 core\nvoid main(){ this is not glsl }", "#version 330 core\nvoid main(){}")
T.check("broken shader returns nil", bad == nil)
T.check("broken shader error includes the compiler log",
    type(err) == "string" and err:find("vertex shader compilation failed") ~= nil, err)

pb.window.destroy(w4)
T.finish()
