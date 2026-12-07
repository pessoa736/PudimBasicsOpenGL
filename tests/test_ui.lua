-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local W, H = 64, 64
local w = pb.window.create(W, H, "ui_test")
if not w then print("  FAIL: window"); os.exit(1) end
pb.renderer.init()

local check = T.check

local near = T.near

-- ui subtable must exist
check("ui table exists", pb.ui ~= nil)
check("set_font is function", type(pb.ui.set_font) == "function")
check("begin_frame is function", type(pb.ui.begin_frame) == "function")
check("end_frame is function", type(pb.ui.end_frame) == "function")
check("label is function", type(pb.ui.label) == "function")
check("panel is function", type(pb.ui.panel) == "function")
check("button is function", type(pb.ui.button) == "function")
check("slider is function", type(pb.ui.slider) == "function")

-- begin/end frame should not crash
pb.renderer.begin_ui(W, H)
local ok_bf = pcall(pb.ui.begin_frame)
check("begin_frame runs", ok_bf)

-- button returns boolean
local clicked = pb.ui.button("test_btn", "Click", 0, 0, 50, 20, 0.5, 0.5, 0.5)
check("button returns boolean", type(clicked) == "boolean")
check("button not clicked (no input)", clicked == false)

-- slider returns number
local val = pb.ui.slider("test_sl", "Test", 0, 30, 50, 10, 0.5, 0.0, 1.0)
check("slider returns number", type(val) == "number")
check("slider value unchanged (no drag)", math.abs(val - 0.5) < 0.01)

-- panel should not crash
local ok_panel = pcall(pb.ui.panel, "TestPanel", 0, 0, 64, 64)
check("panel runs", ok_panel)

local ok_ef = pcall(pb.ui.end_frame)
check("end_frame runs", ok_ef)
pb.renderer.end_ui()

-- Visual: panel draws dark background that we can read
pb.renderer.clear(1.0, 1.0, 1.0, 1.0)  -- white background
pb.renderer.begin_ui(W, H)
pb.ui.begin_frame()
pb.ui.panel(nil, 0, 0, W, H)  -- dark panel covering entire window
pb.ui.end_frame()
pb.renderer.end_ui()
pb.renderer.finish()

local r, g, b = pb.renderer.read_pixel(32, 32, H)
-- panel bg is (0.16, 0.17, 0.20) ≈ (41, 43, 51)
check("panel pixel: dark R", r < 80)
check("panel pixel: dark G", g < 80)
check("panel pixel: dark B", b < 80)
check("panel pixel: not white", r < 200 and g < 200 and b < 200)

-- Visual: button draws colored rect
pb.renderer.clear(0.0, 0.0, 0.0, 1.0)  -- black bg
pb.renderer.begin_ui(W, H)
pb.ui.begin_frame()
pb.ui.button("visual_btn", "", 10, 10, 40, 40, 1.0, 0.0, 0.0)  -- red button, no label
pb.ui.end_frame()
pb.renderer.end_ui()
pb.renderer.finish()

r, g, b = pb.renderer.read_pixel(30, 30, H)
check("button pixel: has red", r > 150)
check("button pixel: low green", g < 80)

pb.window.destroy(w)
T.finish()
