-- UI: checkbox, text input, layouts, keyboard focus and themes.
-- Mouse/keyboard are simulated with input.inject_*.
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local ui, input = pb.ui, pb.input

local W, H = 200, 200
local win = T.window(pb, W, H, "ui widgets")
local font = T.load_font(pb, 16)
if font then ui.set_font(font) end

-- One UI frame: poll (new input frame), apply injected input, draw
local function frame(inject, draw)
    pb.window.poll_events()
    if inject then inject() end
    pb.renderer.clear(0, 0, 0, 1)
    pb.renderer.begin_ui(W, H)
    ui.begin_frame()
    local r = table.pack(draw())
    ui.end_frame()
    pb.renderer.end_ui()
    return table.unpack(r, 1, r.n)
end

local function click_at(x, y)
    return function()
        input.inject_mouse_position(x, y)
        input.inject_mouse_button(input.MOUSE_LEFT, true)
        input.inject_mouse_button(input.MOUSE_LEFT, false)
    end
end
-- Taps a key; with `shift`, Shift is held during the frame (released at the
-- start of the next one, like a real key combination)
local function press(key, shift)
    return function()
        input.inject_key(input.KEY_LEFT_SHIFT, shift and true or false)
        input.inject_key(key, true)
        input.inject_key(key, false)
    end
end

-- ── Button click (tap within one frame) ───────────────────────────────────
local clicked = frame(click_at(30, 20), function() return ui.button("b", "OK", 10, 10, 60, 20) end)
T.check("button: click fires", clicked == true)
clicked = frame(nil, function() return ui.button("b", "OK", 10, 10, 60, 20) end)
T.check("button: no click next frame", clicked == false)
clicked = frame(click_at(150, 150), function() return ui.button("b", "OK", 10, 10, 60, 20) end)
T.check("button: click outside ignored", clicked == false)

-- ── Checkbox ───────────────────────────────────────────────────────────────
local checked = false
checked = frame(click_at(15, 15), function() return ui.checkbox("c", "Som", checked, 10, 10) end)
T.check("checkbox: click toggles on", checked == true)
checked = frame(nil, function() return ui.checkbox("c", "Som", checked, 10, 10) end)
T.check("checkbox: stays on", checked == true)
checked = frame(click_at(15, 15), function() return ui.checkbox{ id = "c", label = "Som", checked = checked, x = 10, y = 10 } end)
T.check("checkbox (table form): click toggles off", checked == false)

-- ── Text input ─────────────────────────────────────────────────────────────
local text = ""
local changed, submitted
text = frame(nil, function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("text_input: unfocused ignores typing", text == "")
frame(click_at(50, 20), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("text_input: click focuses", ui.get_focus() == "name")
T.check("wants_keyboard while typing", ui.wants_keyboard())
text, changed = frame(function() input.inject_text("olá ") end,
    function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("text_input: typed UTF-8", text == "olá " and changed, text)
text, changed = frame(press(input.KEY_BACKSPACE), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("backspace removes one char", text == "olá", text)
text = frame(press(input.KEY_BACKSPACE), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("backspace removes a whole UTF-8 char", text == "ol", text)
text, changed, submitted = frame(press(input.KEY_ENTER), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("enter submits", submitted == true and changed == false)
text = frame(function() input.inject_text("123456789") end,
    function() return ui.text_input{ id = "name", text = text, max_length = 5, x = 10, y = 10, w = 150, h = 24 } end)
T.check("max_length respected", text == "ol123", text)
frame(press(input.KEY_ESCAPE), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("escape drops focus", ui.get_focus() == nil and not ui.wants_keyboard())
frame(click_at(50, 20), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
frame(click_at(190, 190), function() return ui.text_input("name", text, 10, 10, 150, 24) end)
T.check("click elsewhere drops focus", ui.get_focus() == nil)

-- ── Keyboard focus: Tab order, activation, slider keys ─────────────────────
local function form()
    local b1 = ui.button("one", "1", 10, 10, 40, 20)
    local c = ui.checkbox("chk", "x", checked, 10, 40)
    local v = ui.slider("sl", "v", 10, 70, 100, 20, 0.5, 0, 1)
    return b1, c, v
end
frame(nil, form)  -- registers the widgets
frame(press(input.KEY_TAB), form)
T.check("tab focuses the first widget", ui.get_focus() == "one")
frame(press(input.KEY_TAB), form)
T.check("tab moves to the next", ui.get_focus() == "chk")
frame(press(input.KEY_TAB, true), form)
T.check("shift+tab moves back", ui.get_focus() == "one")
local b1 = frame(press(input.KEY_ENTER), form)
T.check("enter activates the focused button", b1 == true)
frame(press(input.KEY_TAB), form)
local _, c = frame(press(input.KEY_SPACE), form)
T.check("space toggles the focused checkbox", c == not checked)
frame(press(input.KEY_TAB), form)
local _, _, v = frame(press(input.KEY_RIGHT), form)
T.check("right arrow increases the focused slider", math.abs(v - 0.55) < 1e-4, v)
frame(press(input.KEY_TAB), form)
T.check("tab wraps around", ui.get_focus() == "one")
ui.set_focus("sl")
frame(nil, form)
T.check("set_focus", ui.get_focus() == "sl")
ui.set_focus(nil)
T.check("set_focus(nil)", ui.get_focus() == nil)
ui.set_focus("ghost")
frame(nil, form)
T.check("focus on a widget that is not drawn is dropped", ui.get_focus() == nil)

-- ── Layouts ────────────────────────────────────────────────────────────────
local rects = {}
local uw, uh
frame(nil, function()
    ui.begin_layout(10, 20, 100, { spacing = 5, item_height = 20 })
    rects[1] = { ui.layout_next() }
    rects[2] = { ui.layout_next(nil, 30) }
    ui.begin_layout(nil, nil, nil, { direction = "row", columns = 2, spacing = 4 })
    rects[3] = { ui.layout_next() }
    rects[4] = { ui.layout_next() }
    ui.end_layout()
    ui.spacer(10)
    rects[5] = { ui.layout_next() }
    uw, uh = ui.end_layout()
end)
local function same(r, e) return r[1] == e[1] and r[2] == e[2] and r[3] == e[3] and r[4] == e[4] end
local function str(r) return table.concat(r, ",") end
T.check("column: first slot", same(rects[1], { 10, 20, 100, 20 }), str(rects[1]))
T.check("column: custom height", same(rects[2], { 10, 45, 100, 30 }), str(rects[2]))
T.check("nested row: first column", same(rects[3], { 10, 80, 48, 20 }), str(rects[3]))
T.check("nested row: second column", same(rects[4], { 62, 80, 48, 20 }), str(rects[4]))
T.check("after row + spacer", same(rects[5], { 10, 120, 100, 20 }), str(rects[5]))
T.check("end_layout returns used size", uw == 100 and uh == 120, uw .. "x" .. uh)

-- Widgets without coordinates use the layout; clicking them works
local hit = frame(click_at(60, 55), function()
    ui.begin_layout(10, 20, 100, { spacing = 5, item_height = 20 })
    local a = ui.button{ id = "la", label = "A" }  -- y 20..40
    local b = ui.button("lb", "B")                -- y 45..65
    ui.end_layout()
    return a, b
end)
T.check("layout button positions", hit == false)
local a, b = frame(click_at(60, 55), function()
    ui.begin_layout(10, 20, 100, { spacing = 5, item_height = 20 })
    local a = ui.button{ id = "la", label = "A" }
    local b = ui.button("lb", "B")
    ui.end_layout()
    return a, b
end)
T.check("second layout button clicked", a == false and b == true)
T.check("widget without position or layout raises",
    not pcall(frame, nil, function() return ui.button("x", "x") end))
T.check("end_layout without begin raises", not pcall(ui.end_layout))
T.check("nested layout needs a parent", not pcall(ui.begin_layout))
T.check("label in layout", pcall(frame, nil, function()
    ui.begin_layout(0, 0, 100)
    ui.label("título")
    ui.label{ text = "x", color = { 1, 0, 0 } }
    ui.end_layout()
end))

-- panel returns its content area
local cx, cy, cw, ch = frame(nil, function() return ui.panel("P", 10, 10, 100, 100) end)
local th = ui.get_theme()
T.check("panel content rect", cx == 10 + th.padding and cy == 10 + th.header_height + th.padding
    and cw == 100 - 2 * th.padding, table.concat({ cx, cy, cw, ch }, ","))

-- ── Theme ──────────────────────────────────────────────────────────────────
T.check("default theme has colors", type(th.button) == "table" and #th.button == 4)
ui.set_theme{ button = { 0, 1, 0 }, corner_radius = 4 }
T.check("set_theme changes only given keys",
    ui.get_theme().button[2] == 1 and ui.get_theme().corner_radius == 4 and ui.get_theme().padding == th.padding)
frame(nil, function() return ui.button("g", "", 50, 50, 100, 100) end)
local r, g = pb.renderer.read_pixel(100, 100, H)
T.check("themed button color is drawn", g > 200 and r < 50, r .. "," .. g)
T.check("unknown theme key raises", not pcall(ui.set_theme, { buton = { 1, 0, 0 } }))
T.check("bad theme color raises", not pcall(ui.set_theme, { button = 3 }))
ui.set_theme(nil)
T.check("set_theme(nil) resets", ui.get_theme().corner_radius == 0 and ui.get_theme().button[2] == th.button[2])

-- colon-call compatibility still works
T.check("ui:label colon call", pcall(frame, nil, function() ui:label("x", 1, 1) end))

pb.window.destroy(win)
T.finish()
