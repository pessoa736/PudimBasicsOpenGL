-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local W, H = 64, 64
local w = pb.window.create(W, H, "render_test")
if not w then print("  FAIL: window"); os.exit(1) end
pb.renderer.init()

local check = T.check

-- Tolerance helper: OpenGL colors can have slight precision differences
local near = T.near

-- ════════ Test 1: clear color is readable ════════
pb.renderer.clear(1.0, 0.0, 0.0, 1.0)  -- solid red
pb.renderer.begin(W, H)
pb.renderer.flush()
pb.renderer.finish()
local r, g, b, a = pb.renderer.read_pixel(32, 32, H)
check("clear red: R ~255", near(r, 255))
check("clear red: G ~0",   near(g, 0))
check("clear red: B ~0",   near(b, 0))
check("clear red: A ~255", near(a, 255))

-- ════════ Test 2: different clear color ════════
pb.renderer.clear(0.0, 0.0, 1.0, 1.0)  -- solid blue
pb.renderer.begin(W, H)
pb.renderer.flush()
pb.renderer.finish()
r, g, b, a = pb.renderer.read_pixel(32, 32, H)
check("clear blue: R ~0",   near(r, 0))
check("clear blue: G ~0",   near(g, 0))
check("clear blue: B ~255", near(b, 255))

-- ════════ Test 3: rect_filled draws the right color ════════
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)  -- black background
pb.renderer.begin(W, H)
pb.renderer.rect_filled(10, 10, 20, 20, 0, 1, 0, 1)  -- green rect
pb.renderer.flush()
pb.renderer.finish()
-- inside the rect
r, g, b, a = pb.renderer.read_pixel(20, 20, H)
check("green rect inside: R ~0",   near(r, 0))
check("green rect inside: G ~255", near(g, 255))
check("green rect inside: B ~0",   near(b, 0))
-- outside the rect (should be black)
r, g, b, a = pb.renderer.read_pixel(5, 5, H)
check("outside rect: R ~0", near(r, 0))
check("outside rect: G ~0", near(g, 0))
check("outside rect: B ~0", near(b, 0))

-- ════════ Test 4: overlapping rects (draw order) ════════
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)
pb.renderer.begin(W, H)
pb.renderer.rect_filled(0, 0, 64, 64, 1, 0, 0, 1)  -- red covers all
pb.renderer.rect_filled(20, 20, 20, 20, 0, 0, 1, 1) -- blue on top
pb.renderer.flush()
pb.renderer.finish()
-- blue rect center
r, g, b, a = pb.renderer.read_pixel(30, 30, H)
check("overlap: blue on top R ~0",   near(r, 0))
check("overlap: blue on top B ~255", near(b, 255))
-- outside blue rect but inside red
r, g, b, a = pb.renderer.read_pixel(5, 5, H)
check("overlap: red underneath R ~255", near(r, 255))
check("overlap: red underneath B ~0",   near(b, 0))

-- ════════ Test 5: circle_filled ════════
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)
pb.renderer.begin(W, H)
pb.renderer.circle_filled(32, 32, 15, 1, 1, 0, 1)  -- yellow center
pb.renderer.flush()
pb.renderer.finish()
r, g, b, a = pb.renderer.read_pixel(32, 32, H)
check("circle center: R ~255", near(r, 255))
check("circle center: G ~255", near(g, 255))
check("circle center: B ~0",   near(b, 0))

-- ════════ Test 6: UI mode renders correctly ════════
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)
pb.renderer.begin_ui(W, H)
pb.renderer.rect_filled(0, 0, 32, 32, 1, 0, 1, 1)  -- magenta
pb.renderer.flush()
pb.renderer.end_ui()
pb.renderer.finish()
r, g, b, a = pb.renderer.read_pixel(16, 16, H)
check("UI mode rect: R ~255", near(r, 255))
check("UI mode rect: G ~0",   near(g, 0))
check("UI mode rect: B ~255", near(b, 255))

-- ════════ Test 7: procedural texture ════════
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)
pb.renderer.begin(W, H)
pb.renderer.flush()
-- create a 1x1 solid cyan texture
local tex = pb.texture.create(1, 1, {0, 255, 255, 255})
check("tex created", tex ~= nil)
if tex then
    tex:draw(10, 10, 20, 20)
    pb.texture.flush()
    pb.renderer.finish()
    r, g, b, a = pb.renderer.read_pixel(20, 20, H)
    check("texture pixel: R ~0",   near(r, 0))
    check("texture pixel: G ~255", near(g, 255))
    check("texture pixel: B ~255", near(b, 255))
    tex:destroy()
else
    pb.renderer.finish()
end

-- ════════ Test 8: gradient rect ════════
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)
pb.renderer.begin(W, H)
pb.renderer.rect_gradient(0, 0, W, H,
    pb.renderer.color(1, 0, 0), pb.renderer.color(0, 0, 1))
pb.renderer.flush()
pb.renderer.finish()
-- top should be mostly red
local tr, tg, tb = pb.renderer.read_pixel(32, 2, H)
-- bottom should be mostly blue
local br2, bg2, bb2 = pb.renderer.read_pixel(32, H - 2, H)
check("gradient top: more red",  tr > 200)
check("gradient top: less blue", tb < 50)
check("gradient bot: less red",  br2 < 50)
check("gradient bot: more blue", bb2 > 200)

pb.window.destroy(w)
T.finish()
