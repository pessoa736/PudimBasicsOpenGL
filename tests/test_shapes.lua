-- Polygons, polylines, arcs and rounded rectangles (read back from the framebuffer)
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local R = pb.renderer

local win = T.window(pb, 100, 100, "shapes")
local fw, fh = pb.window.get_framebuffer_size(win)
local sx, sy = fw / 100, fh / 100  -- HiDPI-safe: draw in framebuffer pixels

local function frame(draw)
    R.clear(0, 0, 0, 1)
    R.begin(fw, fh)
    draw()
    R.finish()
end
local function lit(x, y)
    local r, g, b = R.read_pixel(math.floor(x * sx), math.floor(y * sy), fh)
    return r + g + b > 300
end
local function P(t) -- scale a flat point list
    local o = {}
    for i = 1, #t, 2 do o[i] = t[i] * sx; o[i + 1] = t[i + 1] * sy end
    return o
end

-- Concave "L" shape: filled where the L is, empty in its notch
local L = P({ 10, 10, 50, 10, 50, 40, 90, 40, 90, 90, 10, 90 })
frame(function() R.polygon_filled(L, 1, 1, 1, 1) end)
T.check("concave polygon: inside the vertical bar", lit(20, 20))
T.check("concave polygon: inside the foot", lit(80, 70))
T.check("concave polygon: notch stays empty", not lit(75, 20))

-- Same shape given clockwise / counter-clockwise and as nested points
local rev = {}
for i = #L - 1, 1, -2 do rev[#rev + 1] = L[i]; rev[#rev + 1] = L[i + 1] end
frame(function() R.polygon_filled(rev, 1, 1, 1, 1) end)
T.check("reversed winding fills the same", lit(20, 20) and lit(80, 70) and not lit(75, 20))

local nested = {}
for i = 1, #L, 2 do nested[#nested + 1] = { L[i], L[i + 1] } end
frame(function() R.polygon_filled(nested, { r = 1, g = 1, b = 1 }) end)
T.check("nested {x, y} points + color table", lit(20, 20) and not lit(75, 20))

-- Outline: edge lit, center empty
frame(function()
    R.set_line_width(3 * sx)
    R.polygon(P({ 20, 20, 80, 20, 80, 80, 20, 80 }), 1, 1, 1, 1)
    R.set_line_width(1)
end)
T.check("polygon outline: edge lit", lit(50, 20))
T.check("polygon outline: closing edge lit", lit(20, 50))
T.check("polygon outline: center empty", not lit(50, 50))

-- Polyline is open: no closing segment
frame(function()
    R.set_line_width(3 * sx)
    R.polyline(P({ 20, 20, 80, 20, 80, 80 }), 1, 1, 1, 1)
    R.set_line_width(1)
end)
T.check("polyline: segments lit", lit(50, 20) and lit(80, 50))
T.check("polyline: not closed", not lit(50, 50))

-- Rounded rect: corners cut, center and edge midpoints filled
frame(function() R.rect_rounded_filled(10 * sx, 10 * sy, 80 * sx, 80 * sy, 30 * sx, 1, 1, 1, 1) end)
T.check("rounded rect: center filled", lit(50, 50))
T.check("rounded rect: edge midpoint filled", lit(50, 12))
T.check("rounded rect: corner cut", not lit(12, 12))
frame(function() R.rect_rounded(10 * sx, 10 * sy, 80 * sx, 80 * sy, 20 * sx, 1, 1, 1, 1) end)
T.check("rounded rect outline: center empty", not lit(50, 50))

-- Pie slice 0..90 degrees = bottom-right quadrant (y points down)
frame(function() R.arc_filled(50 * sx, 50 * sy, 40 * sx, 0, 90, 1, 1, 1, 1) end)
T.check("arc_filled: bottom-right quadrant", lit(65, 65))
T.check("arc_filled: top-right empty", not lit(65, 35))
T.check("arc_filled: bottom-left empty", not lit(35, 65))
frame(function()
    R.set_line_width(4 * sx)
    R.arc(50 * sx, 50 * sy, 40 * sx, 180, 360, 1, 1, 1, 1)
    R.set_line_width(1)
end)
T.check("arc: top of the circle lit", lit(50, 10))
T.check("arc: bottom not drawn", not lit(50, 90))

-- Bad input
T.check("odd flat list raises", not pcall(R.polygon_filled, { 1, 2, 3 }, 1, 1, 1))
T.check("too few points raises", not pcall(R.polygon_filled, { 1, 2, 3, 4 }, 1, 1, 1))
T.check("non-number raises", not pcall(R.polygon, { 1, 2, "x", 4 }, 1, 1, 1))
T.check("degenerate polygon is safe", pcall(function()
    frame(function() R.polygon_filled({ 0, 0, 10, 10, 20, 20, 0, 0 }, 1, 1, 1, 1) end)
end))

-- Big polygon (many vertices) crosses the batch limit without breaking
local circle = {}
for i = 0, 29999 do
    local a = i / 30000 * math.pi * 2
    circle[#circle + 1] = 50 * sx + math.cos(a) * 40 * sx
    circle[#circle + 1] = 50 * sy + math.sin(a) * 40 * sy
end
frame(function() R.polygon_filled(circle, 1, 1, 1, 1) end)
T.check("30000-point polygon fills", lit(50, 50) and lit(80, 50) and not lit(5, 5))

pb.window.destroy(win)
T.finish()
