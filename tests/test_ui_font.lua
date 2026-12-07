-- The UI must never use a freed font:
--   * a font passed to ui.set_font stays alive even without other references
--   * font:destroy() on the UI font makes the UI stop drawing text (no crash)
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local win = T.window(pb, 128, 64, "ui_font")
local FW, FH = pb.window.get_framebuffer_size(win)

local function label_pixels()
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin_ui(FW, FH)
    pb.ui.begin_frame()
    pb.ui.label("MMMMMM", 2, 2, 1, 1, 1, 1)
    pb.ui.end_frame()
    pb.renderer.end_ui()
    pb.renderer.finish()
    local lit = 0
    for y = 2, math.min(FH - 1, 30), 2 do
        for x = 2, math.min(FW - 1, 100), 2 do
            if pb.renderer.read_pixel(x, y, FH) > 128 then lit = lit + 1 end
        end
    end
    return lit
end

do
    local font = T.load_font(pb, 24)
    if not font then
        print("  SKIP: no system font found")
        pb.window.destroy(win)
        os.exit(T.SKIP_CODE)
    end
    pb.ui.set_font(font)
end  -- the only Lua reference to the font goes out of scope here

collectgarbage()
collectgarbage()
local ok, lit = pcall(label_pixels)
T.check("UI font survives garbage collection", ok, lit)
T.check("label still draws after GC", ok and lit > 0, lit)

-- Replacing the font releases the old one and keeps working
local f2 = T.load_font(pb, 18)
pb.ui.set_font(f2)
collectgarbage()
ok, lit = pcall(label_pixels)
T.check("label draws with the new font", ok and lit > 0, lit)

-- Destroying the UI font: no crash, text is simply not drawn
f2:destroy()
ok, lit = pcall(label_pixels)
T.check("label after font:destroy() does not crash", ok, lit)
T.check("no text drawn with a destroyed font", ok and lit == 0, lit)

local ok_dead = pcall(pb.ui.set_font, f2)
T.check("set_font with a destroyed font raises an error", not ok_dead)

-- nil clears the font
local ok_nil = pcall(pb.ui.set_font, nil)
T.check("set_font(nil) is allowed", ok_nil)
ok, lit = pcall(label_pixels)
T.check("label without font does not crash", ok and lit == 0, lit)

pb.window.destroy(win)
T.finish()
