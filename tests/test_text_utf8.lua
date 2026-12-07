-- UTF-8 text: accented Latin characters are drawn and measured
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local W, H = 160, 64
local win = T.window(pb, W, H, "utf8")
local font = T.load_font(pb, 32)
if not font then
    print("  SKIP: no system font found")
    pb.window.destroy(win)
    os.exit(T.SKIP_CODE)
end

local function lit_pixels(str)
    local fw, fh = pb.window.get_framebuffer_size(win)
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin(fw, fh)
    font:draw(str, 2, 2, 1, 1, 1, 1)
    pb.renderer.finish()
    local lit = 0
    for y = 0, fh - 1, 2 do
        for x = 0, fw - 1, 2 do
            if pb.renderer.read_pixel(x, y, fh) > 128 then lit = lit + 1 end
        end
    end
    return lit
end

-- Single accented letters draw something
for _, s in ipairs({ "ã", "é", "ç", "Ñ", "ü", "€", "—" }) do
    T.check("draws " .. s, lit_pixels(s) > 0)
end

-- Accents add ink compared to the plain letter
T.check("'ã' has more ink than 'a'", lit_pixels("ã") > lit_pixels("a"))

-- A multi-byte character measures as one glyph, not as two Latin-1 bytes
local wa = font:measure("a")
local wa2 = font:measure("ã")
T.check("'ã' measures like one letter", math.abs(wa2 - wa) < wa * 0.5, wa .. " vs " .. wa2)

local w1 = font:measure("ação")
local w2 = font:measure("acao")
T.check("'ação' width close to 'acao'", math.abs(w1 - w2) < 2, w1 .. " vs " .. w2)

-- Invalid UTF-8 and unsupported codepoints do not crash and draw a fallback
local ok = pcall(function()
    font:draw("\xff\xfe abc \xe2\x82", 0, 0, 1, 1, 1, 1)
    font:draw("日本語 🙂", 0, 0, 1, 1, 1, 1)
    pb.renderer.flush()
end)
T.check("invalid UTF-8 / unsupported glyphs are safe", ok)
T.check("unsupported codepoint draws the '?' fallback", lit_pixels("日") > 0)
T.check("unsupported codepoint measures like '?'",
    math.abs(font:measure("日") - font:measure("?")) < 0.01)

-- Large sizes still pack (atlas grows)
T.check("font:set_size(120) works", font:set_size(120) ~= false)
local big = font:measure("Ação")
T.check("measure after resize", big > w1, big)

pb.window.destroy(win)
T.finish()
