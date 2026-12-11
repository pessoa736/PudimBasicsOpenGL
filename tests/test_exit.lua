-- Closing the Lua state with the audio engine running must not crash: the
-- engine's mixing thread runs code of the module, so it has to stop before
-- Lua unloads the library (it used to crash in ~5% of the runs).
local T = dofile("tests/helper.lua")
T.require_pb()

if package.config:sub(1, 1) == "\\" then
    print("  SKIP: shell quoting in this test is POSIX-only")
    os.exit(T.SKIP_CODE)
end

local lua = "lua"
do
    local i = -1
    while arg[i] do lua = arg[i]; i = i - 1 end
end

local code = 'package.cpath="./?.so;"..package.cpath;local pb=require("PudimBasicsGl");'
    .. 'pb.audio.load("missing.wav");pb.audio.new_group();io.write("END")'
local RUNS = 25
local clean = 0
for _ = 1, RUNS do
    local p = io.popen('"' .. lua .. '" -e ' .. "'" .. code .. "' 2>/dev/null")
    local out = p and p:read("a") or ""
    local ok = p and p:close()
    if ok and out == "END" then clean = clean + 1 end
end
T.check(string.format("process exits cleanly with the audio engine running (%d/%d)", clean, RUNS), clean == RUNS)

T.finish()
