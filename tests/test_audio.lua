-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
T.needs_window()
local pb = T.require_pb()
local w = pb.window.create(1, 1, "audio_test")
if not w then print("  FAIL: window"); os.exit(1) end

local check = T.check

-- audio subtable must exist
check("audio table exists", pb.audio ~= nil)
check("audio.load is a function", type(pb.audio.load) == "function")
check("audio.set_master_volume is function", type(pb.audio.set_master_volume) == "function")
check("audio.get_master_volume is function", type(pb.audio.get_master_volume) == "function")
check("audio.shutdown is a function", type(pb.audio.shutdown) == "function")

-- master volume
local ok_mv = pcall(pb.audio.set_master_volume, 0.5)
check("set_master_volume runs", ok_mv)
local mv = pb.audio.get_master_volume()
check("get_master_volume returns number", type(mv) == "number")
check("master volume ~ 0.5", math.abs(mv - 0.5) < 0.01)

-- loading a non-existent file should return nil
local bad, err = pb.audio.load("non_existent_file.wav")
check("load non-existent returns nil", bad == nil)
check("load non-existent returns error msg", type(err) == "string")

-- shutdown should not error
local ok_sd = pcall(pb.audio.shutdown)
check("shutdown runs", ok_sd)

pb.window.destroy(w)

T.finish()
