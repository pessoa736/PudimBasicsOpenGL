-- Turns a Lua source file into a C header with its text as a string, so the
-- module can carry Lua code without installing extra files.
--
--   lua scripts/embed_lua.lua src/lua/run.lua src/lua/run_lua.h pb_run_lua
--   lua scripts/embed_lua.lua --check src/lua/run.lua src/lua/run_lua.h pb_run_lua
--
-- The header is committed (LuaRocks builds do not run this script); `make`
-- regenerates it when the .lua file changes and tests/test_api.lua checks
-- that it is up to date.

local check = arg[1] == "--check"
local first = check and 2 or 1
local input, output, name = arg[first], arg[first + 1], arg[first + 2]
if not (input and output and name) then
    io.stderr:write("usage: lua scripts/embed_lua.lua [--check] <input.lua> <output.h> <c_name>\n")
    os.exit(2)
end

local function render(source)
    local out = {
        "/* GENERATED from " .. input:gsub("\\", "/") .. " by scripts/embed_lua.lua: do not edit. */",
        "#ifndef " .. name:upper() .. "_H",
        "#define " .. name:upper() .. "_H",
        "",
        "static const char " .. name .. "[] =",
    }
    source = source:gsub("\r\n", "\n")
    for line in source:gmatch("([^\n]*)\n") do
        local escaped = line:gsub("[\\\"]", "\\%0"):gsub("%?%?", "?\\?")  -- no trigraphs
        out[#out + 1] = '    "' .. escaped .. '\\n"'
    end
    out[#out] = out[#out] .. ";"
    out[#out + 1] = ""
    out[#out + 1] = "#endif"
    return table.concat(out, "\n") .. "\n"
end

local f = assert(io.open(input, "rb"))
local header = render(f:read("a"))
f:close()

local current
local existing = io.open(output, "rb")
if existing then
    current = existing:read("a"):gsub("\r\n", "\n")  -- CRLF in a Windows checkout
    existing:close()
end

if check then
    if current ~= header then
        print("out of date: " .. output .. " (run `make` or scripts/embed_lua.lua)")
        os.exit(1)
    end
    os.exit(0)
end

if current ~= header then
    local w = assert(io.open(output, "wb"))
    w:write(header)
    w:close()
end
