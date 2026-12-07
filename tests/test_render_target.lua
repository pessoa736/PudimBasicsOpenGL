-- Render targets (draw into a texture), blend modes, texture filter/wrap and
-- draw_quad
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local R = pb.renderer

local win = T.window(pb, 64, 64, "render target")
local fw, fh = pb.window.get_framebuffer_size(win)

local function px(x, y) return R.read_pixel(x, y, fh) end
local function rgb(x, y) local r, g, b = px(x, y) return string.format("%d,%d,%d", r, g, b) end

-- ── Creation ───────────────────────────────────────────────────────────────
local rt = pb.texture.create_target(32, 32)
T.check("create_target returns a texture", rt ~= nil)
T.check("is_target", rt:is_target())
T.check("normal textures are not targets", not pb.texture.create(1, 1, { 1, 1, 1, 255 }):is_target())
local bad, err = pb.texture.create_target(0, 10)
T.check("invalid size returns nil, err", bad == nil and type(err) == "string")
local plain = pb.texture.create(1, 1, { 255, 255, 255, 255 })
local okp, errp = R.set_target(plain)
T.check("set_target on a normal texture fails", okp == nil and errp:find("not a render target"), errp)

-- ── Draw into the target: top half red, bottom half blue ─────────────────
R.clear(0, 0, 0, 1)
R.begin(fw, fh)
T.check("set_target returns true", R.set_target(rt) == true)
T.check("get_target returns it", R.get_target() == rt)
R.clear(0, 0, 0, 0)
R.rect_filled(0, 0, 32, 16, 1, 0, 0, 1)
R.rect_filled(0, 16, 32, 16, 0, 0, 1, 1)
-- read_pixel uses target coordinates while bound
local r, g, b = px(4, 4)
T.check("read_pixel in target: top is red", T.near(r, 255) and T.near(b, 0), rgb(4, 4))
r, g, b = px(4, 28)
T.check("read_pixel in target: bottom is blue", T.near(b, 255) and T.near(r, 0), rgb(4, 28))
R.set_target(nil)
T.check("get_target nil after reset", R.get_target() == nil)

-- Window was not touched by drawing into the target
r, g, b = px(fw // 2, fh // 2)
T.check("window not drawn on while target bound", T.near(r, 0) and T.near(g, 0) and T.near(b, 0), rgb(fw // 2, fh // 2))

-- ── Draw the target on the window: orientation preserved ───────────────────
rt:draw(0, 0, fw, fh)
R.finish()
r, g, b = px(fw // 2, fh // 4)
T.check("target drawn: top is red (not upside down)", T.near(r, 255) and T.near(b, 0), rgb(fw // 2, fh // 4))
r, g, b = px(fw // 2, fh * 3 // 4)
T.check("target drawn: bottom is blue", T.near(b, 255) and T.near(r, 0), rgb(fw // 2, fh * 3 // 4))

-- finish() returns to the window if the target was left bound
R.begin(fw, fh)
R.set_target(rt)
R.finish()
T.check("finish() unbinds the target", R.get_target() == nil)

-- ── Blend modes ────────────────────────────────────────────────────────────
T.check("default blend mode is alpha", R.get_blend_mode() == "alpha")
T.check("invalid blend mode raises", not pcall(R.set_blend_mode, "nope"))

local function blend_case(mode, bg, fg)
    R.clear(bg[1], bg[2], bg[3], 1)
    R.begin(fw, fh)
    R.set_blend_mode(mode)
    R.rect_filled(0, 0, fw, fh, fg[1], fg[2], fg[3], fg[4])
    R.finish()
    R.set_blend_mode("alpha")
    return px(fw // 2, fh // 2)
end

r, g, b = blend_case("alpha", { 0, 0, 1 }, { 1, 0, 0, 0.5 })
T.check("alpha: 50% red over blue", T.near(r, 128, 8) and T.near(b, 128, 8), r .. "," .. g .. "," .. b)
r, g, b = blend_case("add", { 0, 0, 0.5 }, { 0.5, 0, 0.5, 1 })
T.check("add: colors sum", T.near(r, 128, 8) and T.near(b, 255, 8), r .. "," .. g .. "," .. b)
r, g, b = blend_case("multiply", { 1, 0.5, 1 }, { 0.5, 1, 0, 1 })
T.check("multiply: colors multiply", T.near(r, 128, 8) and T.near(g, 128, 8) and T.near(b, 0, 8), r .. "," .. g .. "," .. b)
r, g, b = blend_case("none", { 0, 0, 1 }, { 1, 0, 0, 0.1 })
T.check("none: overwrites ignoring alpha", T.near(r, 255, 8) and T.near(b, 0, 8), r .. "," .. g .. "," .. b)
R.enable_blend(false)
T.check("enable_blend(false) = none", R.get_blend_mode() == "none")
R.enable_blend(true)
T.check("enable_blend(true) = alpha", R.get_blend_mode() == "alpha")

-- ── Texture filter / wrap ──────────────────────────────────────────────────
-- 2x1 texture: black | white. Nearest gives a hard edge, linear a gradient.
local bw = pb.texture.create(2, 1, { 0, 0, 0, 255, 255, 255, 255, 255 })
local function sample_mid(filter)
    bw:set_filter(filter)
    R.clear(0, 0, 0, 1)
    R.begin(fw, fh)
    bw:draw(0, 0, fw, fh)
    R.finish()
    return (px(fw // 2 - 4, fh // 2))
end
local near_v = sample_mid("nearest")
local lin_v = sample_mid("linear")
T.check("nearest: hard edge (left half black)", T.near(near_v, 0, 8), near_v)
T.check("linear: blended near the edge", lin_v > 20 and lin_v < 235, lin_v)
T.check("invalid filter raises", not pcall(bw.set_filter, bw, "cubic"))

-- repeat: UVs 0..2 show the texture twice
local red_blue = pb.texture.create(2, 1, { 255, 0, 0, 255, 0, 0, 255, 255 })
red_blue:set_wrap("repeat")
R.clear(0, 0, 0, 1)
R.begin(fw, fh)
red_blue:draw_quad({ 0, 0, fw, 0, fw, fh, 0, fh }, { 0, 0, 2, 0, 2, 1, 0, 1 })
R.finish()
-- 4 columns: red, blue, red, blue
r, g, b = px(fw * 5 // 8, fh // 2)
T.check("repeat wrap tiles the texture", T.near(r, 255) and T.near(b, 0), rgb(fw * 5 // 8, fh // 2))
T.check("invalid wrap raises", not pcall(red_blue.set_wrap, red_blue, "tile"))

-- draw_quad default UVs + bad arguments
R.clear(0, 0, 0, 1)
R.begin(fw, fh)
plain:draw_quad({ 0, 0, fw, 0, fw, fh, 0, fh }, nil, 0, 1, 0, 1)
R.finish()
r, g, b = px(fw // 2, fh // 2)
T.check("draw_quad with tint", T.near(g, 255) and T.near(r, 0), rgb(fw // 2, fh // 2))
T.check("draw_quad needs 8 numbers", not pcall(plain.draw_quad, plain, { 0, 0, 1, 1 }))

-- ── Lifecycle: destroying the bound target is safe ─────────────────────────
R.begin(fw, fh)
R.set_target(rt)
rt:destroy()
T.check("destroying the bound target unbinds it", R.get_target() == nil)
R.rect_filled(0, 0, fw, fh, 1, 1, 0, 1)
R.finish()
r, g, b = px(fw // 2, fh // 2)
T.check("drawing goes to the window afterwards", T.near(r, 255) and T.near(g, 255) and T.near(b, 0), rgb(fw // 2, fh // 2))

local rt2 = pb.texture.create_target(8, 8)
pb.window.destroy(win)
T.check("target invalid after its window is gone", not rt2:is_valid())
local ok_stale = R.set_target(rt2)
T.check("set_target on a stale target fails cleanly", ok_stale == nil)
T.finish()
