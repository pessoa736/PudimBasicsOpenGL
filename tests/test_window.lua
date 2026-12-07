-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local check = T.check

-- Create a window
local w = pb.window.create(320, 240, "window_test")
check("window created", w ~= nil)

if w then
    -- get_size
    local ww, wh = pb.window.get_size(w)
    check("get_size width", ww == 320)
    check("get_size height", wh == 240)

    -- should_close
    check("should_close is false", pb.window.should_close(w) == false)

    -- set/get title
    local ok_title = pcall(pb.window.set_title, w, "new_title")
    check("set_title runs", ok_title)

    -- vsync
    local vsync = pb.window.get_vsync(w)
    check("get_vsync returns bool", type(vsync) == "boolean")
    local ok_vs = pcall(pb.window.set_vsync, w, true)
    check("set_vsync runs", ok_vs)

    -- fullscreen
    local fs = pb.window.is_fullscreen(w)
    check("is_fullscreen returns bool", type(fs) == "boolean")
    check("not fullscreen initially", fs == false)

    -- position
    local px, py = pb.window.get_position(w)
    check("get_position x is number", type(px) == "number")
    check("get_position y is number", type(py) == "number")

    -- focus
    check("is_focused returns bool", type(pb.window.is_focused(w)) == "boolean")

    -- OOP style
    local ww2, wh2 = w:get_size()
    check("OOP get_size works", ww2 == 320 and wh2 == 240)
    check("OOP should_close works", w:should_close() == false)

    -- swap_buffers and poll_events should not crash
    local ok_sb = pcall(pb.window.swap_buffers, w)
    check("swap_buffers runs", ok_sb)
    local ok_pe = pcall(pb.window.poll_events)
    check("poll_events runs", ok_pe)

    pb.window.destroy(w)
    check("window destroyed", true)
end

T.finish()
