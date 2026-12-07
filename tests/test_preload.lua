-- Ported from scripts/test_preload.sh
-- The module must load and create a window without LD_PRELOAD tricks.
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local ok, w = pcall(pb.window.create, 1, 1, "test")
T.check("window created without LD_PRELOAD", ok and w ~= nil, w)
if ok and w then pb.window.destroy(w) end
T.finish()
