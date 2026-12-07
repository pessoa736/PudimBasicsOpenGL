-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local W, H = 64, 64
local w = pb.window.create(W, H, "texture_test")
if not w then print("  FAIL: window"); os.exit(1) end
pb.renderer.init()

local check = T.check

local near = T.near

-- texture subtable
check("texture table exists", pb.texture ~= nil)
check("texture.load is function", type(pb.texture.load) == "function")
check("texture.create is function", type(pb.texture.create) == "function")
check("texture.flush is function", type(pb.texture.flush) == "function")
check("texture.load_with_colorkey is function", type(pb.texture.load_with_colorkey) == "function")

-- create a 2x2 texture: R, G, B, White
local tex = pb.texture.create(2, 2, {
    255, 0, 0, 255,    -- red
    0, 255, 0, 255,    -- green
    0, 0, 255, 255,    -- blue
    255, 255, 255, 255 -- white
})
check("create 2x2 succeeds", tex ~= nil)

if tex then
    local tw, th = tex:get_size()
    check("get_size width == 2", tw == 2)
    check("get_size height == 2", th == 2)
    check("get_width == 2", tex:get_width() == 2)
    check("get_height == 2", tex:get_height() == 2)

    -- draw and verify pixels
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(W, H)
    pb.renderer.flush()
    tex:draw(0, 0, W, H)
    pb.texture.flush()
    pb.renderer.finish()

    -- top-left quadrant should be red (the texture is 2x2 scaled to 64x64)
    local r, g, b = pb.renderer.read_pixel(8, 8, H)
    check("tex draw top-left: red", r > 200 and g < 50 and b < 50)
    -- top-right quadrant should be green
    r, g, b = pb.renderer.read_pixel(48, 8, H)
    check("tex draw top-right: green", g > 200 and r < 50 and b < 50)
    -- bottom-left should be blue
    r, g, b = pb.renderer.read_pixel(8, 48, H)
    check("tex draw bottom-left: blue", b > 200 and r < 50 and g < 50)
    -- bottom-right should be white
    r, g, b = pb.renderer.read_pixel(48, 48, H)
    check("tex draw bottom-right: white", r > 200 and g > 200 and b > 200)

    -- tinted draw
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(W, H)
    pb.renderer.flush()
    -- tint white texture region with pure red tint
    tex:draw_tinted(0, 0, W, H, 1.0, 0.0, 0.0, 1.0)
    pb.texture.flush()
    pb.renderer.finish()
    -- bottom-right was white (1,1,1) * red tint (1,0,0) = red
    r, g, b = pb.renderer.read_pixel(48, 48, H)
    check("tinted draw: white*red=red", r > 200 and g < 50)

    tex:destroy()
    check("tex destroy runs", true)

    -- methods on destroyed texture return nil (nullable pointer pattern)
    local w_dead, h_dead = tex:get_size()
    check("dead texture returns nil", w_dead == nil and h_dead == nil)
end

-- load non-existent file
local bad, err2 = pb.texture.load("non_existent_image_12345.png")
check("load bad file returns nil", bad == nil)
check("load bad file has error", type(err2) == "string")

pb.window.destroy(w)
T.finish()
