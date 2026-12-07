-- Rendering precision: sub-pixel coordinates, thick lines and point size.
-- Coordinates are in framebuffer pixels (renderer.begin(fb_w, fb_h)) so the
-- checks hold on HiDPI screens too.
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local win = T.window(pb, 128, 128, "render_float")
T.check("renderer.init", pb.renderer.init() == true)
local FW, FH = pb.window.get_framebuffer_size(win)
if FW < 120 or FH < 120 then
    print(string.format("  FAIL: framebuffer too small (%dx%d)", FW, FH))
    os.exit(1)
end

local BLACK, WHITE = { 0, 0, 0 }, { 255, 255, 255 }
local RED, GREEN, BLUE = { 255, 0, 0 }, { 0, 255, 0 }, { 0, 0, 255 }

local function frame(draw)
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(FW, FH)
    draw()
    pb.renderer.finish()
end

local function px(name, x, y, expected, tol)
    T.check_pixel(name, pb, x, y, FH, expected, tol)
end

-- ── Sub-pixel rectangles (coordinates used to be truncated to integers) ────
frame(function()
    -- spans x 10 .. 20.6: pixel 20 (center 20.5) is covered
    pb.renderer.rect_filled(10, 10, 10.6, 10, 1, 1, 1, 1)
    -- spans x 30.6 .. 35.6: pixel 30 (center 30.5) is not, pixel 35 is
    pb.renderer.rect_filled(30.6, 10, 5, 10, 1, 1, 1, 1)
end)
px("fractional width covers pixel 20", 20, 15, WHITE)
px("fractional x leaves pixel 30 empty", 30, 15, BLACK)
px("fractional x covers pixel 35", 35, 15, WHITE)

-- Same for textures
local tex = pb.texture.create(1, 1, { 255, 255, 255, 255 })
frame(function()
    tex:draw(40.6, 40, 5, 5)
end)
px("texture at fractional x leaves pixel 40 empty", 40, 42, BLACK)
px("texture at fractional x covers pixel 45", 45, 42, WHITE)

-- ── Thick lines (wide GL lines do not exist in the core profile) ───────────
pb.renderer.set_line_width(8)
T.check("get_line_width", pb.renderer.get_line_width() == 8)
frame(function()
    pb.renderer.line(10, 60, 110, 60, 1, 0, 0, 1)
end)
px("thick line center", 60, 60, RED)
px("thick line 3px off center", 60, 63, RED)
px("thick line 3px off center (other side)", 60, 57, RED)
px("outside thick line", 60, 66, BLACK)
px("butt cap: nothing before the start", 6, 60, BLACK)

-- Thick rectangle outline, translucent: corners must not be blended twice
pb.renderer.set_line_width(6)
frame(function()
    pb.renderer.rect(20, 20, 60, 60, 0, 1, 0, 0.5)
end)
local er, eg = pb.renderer.read_pixel(50, 20, FH)
local cr, cg = pb.renderer.read_pixel(20, 20, FH)
T.check("thick rect edge drawn", eg > 100, eg)
T.check("thick rect corner blends like the edge (no overlap)", T.near(cg, eg, 3) and T.near(cr, er, 3),
    string.format("corner g=%d edge g=%d", cg, eg))
px("thick rect inner side of the edge", 22, 50, { 0, eg, 0 }, 6)
px("thick rect interior empty", 50, 50, BLACK)

-- Thick circle (ring)
frame(function()
    pb.renderer.circle(64, 64, 30, 0, 0, 1, 1)
end)
px("thick circle on radius", 94, 64, BLUE)
px("thick circle 2px outside radius", 96, 64, BLUE)
px("thick circle center empty", 64, 64, BLACK)

-- Thick triangle outline
frame(function()
    pb.renderer.triangle(20, 100, 100, 100, 60, 20, 1, 1, 1, 1)
end)
px("thick triangle bottom edge", 60, 102, WHITE)
px("thick triangle interior empty", 60, 80, BLACK)

-- Back to 1px: lines are thin again
pb.renderer.set_line_width(1)
frame(function()
    pb.renderer.line(10, 60, 110, 60, 1, 0, 0, 1)
end)
px("thin line does not reach 3px off center", 60, 63, BLACK)

pb.renderer.set_line_width(0)
T.check("line width is clamped to >= 1", pb.renderer.get_line_width() == 1)

-- ── Point size (needs gl_PointSize in the shader) ──────────────────────────
pb.renderer.set_point_size(6)
T.check("get_point_size", pb.renderer.get_point_size() == 6)
frame(function()
    pb.renderer.pixel(50, 50, 0, 1, 0, 1)
end)
px("point center", 50, 50, GREEN)
px("point covers 2px away", 52, 52, GREEN)
px("point does not cover 5px away", 55, 55, BLACK)
pb.renderer.set_point_size(1)
frame(function()
    pb.renderer.pixel(50, 50, 0, 1, 0, 1)
end)
px("1px point", 50, 50, GREEN)
px("1px point does not spread", 52, 52, BLACK)

-- ── Large batches split on whole primitives ───────────────────────────────
frame(function()
    for i = 1, 20000 do  -- 120k vertices: several flushes
        pb.renderer.rect_filled(0, 0, FW, FH, 1, 1, 1, 1)
    end
    pb.renderer.rect_filled(0, 0, FW, FH, 0, 0, 1, 1)
end)
px("big batch: last rect on top", 64, 64, BLUE)

tex:destroy()
pb.window.destroy(win)
T.finish()
