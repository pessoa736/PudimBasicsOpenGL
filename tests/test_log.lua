-- Leveled logging: API, default level, and nothing written to stdout.
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

T.check("default level is warn", pb.get_log_level() == "warn", pb.get_log_level())

for _, level in ipairs({ "none", "error", "warn", "info", "debug" }) do
    pb.set_log_level(level)
    T.check("set/get " .. level, pb.get_log_level() == level)
end

local ok = pcall(pb.set_log_level, "loud")
T.check("invalid level raises an error", not ok)
pb.set_log_level("warn")

-- A child process triggers a warning (missing font) at the most verbose
-- level: stdout must stay empty, messages only go to stderr.
local lua = "lua"
do
    local i = -1
    while arg[i] do lua = arg[i]; i = i - 1 end
end
local is_windows = package.config:sub(1, 1) == "\\"
if is_windows then
    print("  SKIP: stdout check (shell quoting differs on Windows)")
else
    local code = 'package.cpath="./?.so;"..package.cpath;'
        .. 'local pb=require("PudimBasicsGl");pb.set_log_level("debug");'
        .. 'pb.text.load("missing_font.ttf");pb.audio.load("missing.wav");io.write("END")'
    local p = io.popen('"' .. lua .. '" -e ' .. "'" .. code .. "' 2>/dev/null")
    local out = p and p:read("a") or ""
    if p then p:close() end
    T.check("library writes nothing to stdout", out == "END", out)
end

T.finish()
