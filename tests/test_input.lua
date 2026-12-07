-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local w = pb.window.create(1, 1, "input_test")
if not w then print("  FAIL: window"); os.exit(1) end

local check = T.check

-- == Keyboard tests ==
-- input subtable must exist
check("input table exists", pb.input ~= nil)
check("is_key_pressed is a function", type(pb.input.is_key_pressed) == "function")
check("is_key_released is a function", type(pb.input.is_key_released) == "function")

-- key constants must be integers
check("KEY_SPACE is integer", type(pb.input.KEY_SPACE) == "number" and pb.input.KEY_SPACE == math.floor(pb.input.KEY_SPACE))
check("KEY_ESCAPE is integer", type(pb.input.KEY_ESCAPE) == "number")
check("KEY_W is integer", type(pb.input.KEY_W) == "number")
check("KEY_A is integer", type(pb.input.KEY_A) == "number")
check("KEY_S is integer", type(pb.input.KEY_S) == "number")
check("KEY_D is integer", type(pb.input.KEY_D) == "number")
check("KEY_UP is integer", type(pb.input.KEY_UP) == "number")
check("KEY_LEFT_SHIFT is integer", type(pb.input.KEY_LEFT_SHIFT) == "number")
check("KEY_F1 is integer", type(pb.input.KEY_F1) == "number")
check("KEY_0 is integer", type(pb.input.KEY_0) == "number")

-- no key should be pressed in a fresh headless window
check("SPACE not pressed", pb.input.is_key_pressed(pb.input.KEY_SPACE) == false)
check("ESCAPE not pressed", pb.input.is_key_pressed(pb.input.KEY_ESCAPE) == false)
check("W not pressed", pb.input.is_key_pressed(pb.input.KEY_W) == false)

-- keys should report released
check("SPACE is released", pb.input.is_key_released(pb.input.KEY_SPACE) == true)
check("W is released", pb.input.is_key_released(pb.input.KEY_W) == true)

-- == Mouse tests ==
check("is_mouse_button_pressed is a function", type(pb.input.is_mouse_button_pressed) == "function")
check("get_mouse_position is a function", type(pb.input.get_mouse_position) == "function")
check("set_mouse_position is a function", type(pb.input.set_mouse_position) == "function")
check("set_cursor_visible is a function", type(pb.input.set_cursor_visible) == "function")
check("set_cursor_locked is a function", type(pb.input.set_cursor_locked) == "function")

-- mouse button constants
check("MOUSE_LEFT is integer", type(pb.input.MOUSE_LEFT) == "number")
check("MOUSE_RIGHT is integer", type(pb.input.MOUSE_RIGHT) == "number")
check("MOUSE_MIDDLE is integer", type(pb.input.MOUSE_MIDDLE) == "number")

-- no mouse button should be pressed
check("LEFT not pressed", pb.input.is_mouse_button_pressed(pb.input.MOUSE_LEFT) == false)
check("RIGHT not pressed", pb.input.is_mouse_button_pressed(pb.input.MOUSE_RIGHT) == false)
check("MIDDLE not pressed", pb.input.is_mouse_button_pressed(pb.input.MOUSE_MIDDLE) == false)

-- get_mouse_position should return two numbers
local mx, my = pb.input.get_mouse_position()
check("mouse pos x is number", type(mx) == "number")
check("mouse pos y is number", type(my) == "number")

-- set_mouse_position should not error
local ok_smp = pcall(pb.input.set_mouse_position, 50, 50)
check("set_mouse_position runs", ok_smp)

-- cursor visibility/lock should not error
local ok_cv = pcall(pb.input.set_cursor_visible, true)
check("set_cursor_visible runs", ok_cv)
local ok_cl = pcall(pb.input.set_cursor_locked, false)
check("set_cursor_locked runs", ok_cl)

pb.window.destroy(w)

T.finish()
