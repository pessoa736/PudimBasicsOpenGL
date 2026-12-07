-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local w = pb.window.create(1, 1, "text_test")
if not w then print("  FAIL: window"); os.exit(1) end

local check = T.check

-- text subtable must exist
check("text table exists", pb.text ~= nil)
check("text.load is a function", type(pb.text.load) == "function")
check("text.flush is a function", type(pb.text.flush) == "function")

-- loading a non-existent font should return nil
local bad, err = pb.text.load("non_existent_font.ttf")
check("load non-existent returns nil", bad == nil)
check("load non-existent returns error msg", type(err) == "string")

-- Try to load a system font for deeper testing
local font_paths = {
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/TTF/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    "/usr/share/fonts/truetype/freefont/FreeSans.ttf",
}
local font = nil
for _, fp in ipairs(font_paths) do
    font = pb.text.load(fp, 24)
    if font then break end
end

if font then
    check("font loaded", true)
    check("font is userdata", type(font) == "userdata")

    -- get_size
    local sz = font:get_size()
    check("get_size returns number", type(sz) == "number")
    check("get_size == 24", math.abs(sz - 24) < 0.01)

    -- get_line_height
    local lh = font:get_line_height()
    check("get_line_height returns number", type(lh) == "number")
    check("line_height > 0", lh > 0)

    -- measure
    local tw, th = font:measure("Hello")
    check("measure returns width", type(tw) == "number" and tw > 0)
    check("measure returns height", type(th) == "number" and th > 0)

    -- empty string measure
    local ew, eh = font:measure("")
    check("empty measure width == 0", ew == 0)

    -- set_size
    local ok_ss = pcall(font.set_size, font, 32)
    check("set_size runs", ok_ss)
    local new_sz = font:get_size()
    check("new size == 32", math.abs(new_sz - 32) < 0.01)

    -- draw should not error (needs renderer begin)
    pb.renderer.init()
    pb.renderer.begin(1, 1)
    pb.renderer.flush()
    local ok_draw = pcall(font.draw, font, "Test", 0, 0, 1, 1, 1)
    check("draw runs", ok_draw)
    pb.text.flush()
    pb.renderer.finish()

    -- destroy
    font:destroy()
    check("destroy runs", true)

    -- methods on destroyed font should error
    local ok_dead = pcall(font.get_size, font)
    check("dead font errors", not ok_dead)
else
    print("  SKIP: no system font found for deeper tests")
end

pb.window.destroy(w)

T.finish()
