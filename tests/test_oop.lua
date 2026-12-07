-- Object-style (colon) calls on modules work without a window.
-- Ported from scripts/test_oop.lua.
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

local function no_error(name, fn, ...)
    local ok, err = pcall(fn, ...)
    T.check(name, ok, err)
end

no_error("time.get()", pb.time.get)
no_error("time:get()", function() return pb.time:get() end)
no_error("time.update()", pb.time.update)
no_error("time:update()", function() pb.time:update() end)
no_error("time:sleep(0.01)", function() pb.time:sleep(0.01) end)
no_error("texture.flush() without context", pb.texture.flush)
no_error("texture:flush() without context", function() pb.texture:flush() end)

T.finish()
