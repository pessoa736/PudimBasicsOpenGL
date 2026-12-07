-- Frame-based input: just pressed/released, scroll, typed text, gamepads,
-- window event callbacks. Uses input.inject_* to simulate the OS.
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local input = pb.input

local win = T.window(pb, 64, 64, "input events")
local K = input.KEY_SPACE

local function frame() pb.window.poll_events() end

-- ── Keys ───────────────────────────────────────────────────────────────────
frame()
input.inject_key(K, true)
T.check("pressed after inject", input.is_key_pressed(K))
T.check("just_pressed in the same frame", input.is_key_just_pressed(K))
T.check("repeated on the first press", input.is_key_repeated(K))
T.check("not just_released", not input.is_key_just_released(K))

frame()
T.check("still held next frame", input.is_key_pressed(K))
T.check("just_pressed cleared next frame", not input.is_key_just_pressed(K))
T.check("not repeated without OS repeat", not input.is_key_repeated(K))

input.inject_key(K, "repeat")
T.check("repeated after OS repeat", input.is_key_repeated(K))
T.check("repeat is not a new press", not input.is_key_just_pressed(K))

frame()
input.inject_key(K, false)
T.check("released", input.is_key_released(K) and not input.is_key_pressed(K))
T.check("just_released", input.is_key_just_released(K))
frame()
T.check("just_released cleared", not input.is_key_just_released(K))

-- press + release within one frame still counts as a press
input.inject_key(input.KEY_A, true)
input.inject_key(input.KEY_A, false)
T.check("tap within a frame: just_pressed", input.is_key_just_pressed(input.KEY_A))
T.check("tap within a frame: just_released", input.is_key_just_released(input.KEY_A))
T.check("tap within a frame: not held", not input.is_key_pressed(input.KEY_A))
frame()

T.check("invalid key codes are false", not input.is_key_pressed(-1) and not input.is_key_just_pressed(99999))
T.check("F12 constant", input.KEY_F12 ~= nil and input.KEY_F5 ~= nil and input.KEY_DELETE ~= nil)

-- ── Mouse ──────────────────────────────────────────────────────────────────
local M = input.MOUSE_LEFT
input.inject_mouse_button(M, true)
T.check("mouse just_pressed", input.is_mouse_button_just_pressed(M) and input.is_mouse_button_pressed(M))
frame()
T.check("mouse held, edge cleared", input.is_mouse_button_pressed(M) and not input.is_mouse_button_just_pressed(M))
input.inject_mouse_button(M, false)
T.check("mouse just_released", input.is_mouse_button_just_released(M))
frame()

-- ── Scroll ─────────────────────────────────────────────────────────────────
local sx, sy = input.get_scroll()
T.check("no scroll by default", sx == 0 and sy == 0)
input.inject_scroll(0, 1)
input.inject_scroll(0.5, 2)
sx, sy = input.get_scroll()
T.check("scroll accumulates within a frame", sx == 0.5 and sy == 3, sx .. "," .. sy)
frame()
sx, sy = input.get_scroll()
T.check("scroll resets each frame", sx == 0 and sy == 0)

-- ── Text ───────────────────────────────────────────────────────────────────
T.check("no text by default", input.get_text() == "")
input.inject_text("olá")
input.inject_text(" ç€")
T.check("typed text is UTF-8", input.get_text() == "olá ç€", input.get_text())
frame()
T.check("text resets each frame", input.get_text() == "")

-- ── Gamepads (functions must be safe for ids without a gamepad) ───────────
local pads = input.get_gamepads()
T.check("get_gamepads returns a table", type(pads) == "table")
local used = {}
for _, id in ipairs(pads) do
    used[id] = true
    T.check("connected gamepad " .. id .. " has a name", type(input.get_gamepad_name(id)) == "string")
end
local free
for id = 16, 1, -1 do if not used[id] then free = id break end end
T.check("free gamepad id is not connected", input.is_gamepad_connected(free) == false)
T.check("missing gamepad: axis 0", input.get_gamepad_axis(free, input.GAMEPAD_AXIS_LEFT_X) == 0)
T.check("missing gamepad: buttons false",
    not input.is_gamepad_button_pressed(free, input.GAMEPAD_A)
    and not input.is_gamepad_button_just_pressed(free, input.GAMEPAD_A))
T.check("missing gamepad: no name", input.get_gamepad_name(free) == nil)
T.check("out-of-range gamepad ids are safe", input.is_gamepad_connected(0) == false
    and input.is_gamepad_connected(99) == false)

-- ── Window callbacks ───────────────────────────────────────────────────────
local resized
pb.window.on_resize(win, function(w, h) resized = { w, h } end)
pb.window.set_size(win, 100, 80)
for _ = 1, 50 do
    frame()
    if resized then break end
    pb.time.sleep(0.01)
end
T.check("on_resize called after set_size", resized ~= nil)
if resized then
    local fw, fh = pb.window.get_framebuffer_size(win)
    T.check("on_resize gets the framebuffer size", resized[1] == fw and resized[2] == fh,
        resized[1] .. "x" .. resized[2] .. " vs " .. fw .. "x" .. fh)
end

local ok = pcall(pb.window.on_focus, win, function() end)
T.check("on_focus accepts a function", ok)
T.check("on_resize(nil) clears", pcall(pb.window.on_resize, win, nil))
T.check("on_resize rejects non-functions", not pcall(pb.window.on_resize, win, 42))

-- An error inside a callback propagates out of poll_events
pb.window.on_resize(win, function() error("boom") end)
pb.window.set_size(win, 120, 90)
local raised
for _ = 1, 50 do
    local okp, err = pcall(frame)
    if not okp then raised = err break end
    pb.time.sleep(0.01)
end
T.check("callback errors propagate from poll_events", raised and tostring(raised):find("boom"), raised)
pb.window.on_resize(win, nil)

pb.window.destroy(win)
T.finish()
