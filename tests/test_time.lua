-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()

local check = T.check

-- Need a window so GLFW is initialized (glfwGetTime requires it)
local w = pb.window.create(1, 1, "time_test")

check("time table exists", pb.time ~= nil)
check("update is function", type(pb.time.update) == "function")
check("delta is function", type(pb.time.delta) == "function")
check("get is function", type(pb.time.get) == "function")
check("fps is function", type(pb.time.fps) == "function")
check("sleep is function", type(pb.time.sleep) == "function")

-- update should not crash
pb.time.update()
check("update runs", true)

-- delta returns number
local dt = pb.time.delta()
check("delta returns number", type(dt) == "number")
check("delta >= 0", dt >= 0)

-- get returns number
local t = pb.time.get()
check("get returns number", type(t) == "number")
check("get >= 0", t >= 0)

-- fps returns number
local fps = pb.time.fps()
check("fps returns number", type(fps) == "number")

-- sleep should actually wait (wall clock) without burning CPU
local before, cpu_before = pb.time.get(), os.clock()
pb.time.sleep(0.05)
local after, cpu_after = pb.time.get(), os.clock()
check("sleep waits", (after - before) >= 0.045)
check("sleep does not busy-wait", (cpu_after - cpu_before) < 0.03)

-- multiple updates should advance time
pb.time.update()
pb.time.sleep(0.01)
pb.time.update()
local dt2 = pb.time.delta()
check("delta after sleep > 0", dt2 > 0)

pb.window.destroy(w)
T.finish()
