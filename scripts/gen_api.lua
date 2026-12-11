-- Generates the API documentation from api/*.lua.
--
--   lua scripts/gen_api.lua           write the generated files
--   lua scripts/gen_api.lua --check   only report files that are out of date (exit 1)
--
-- Run from the repository root. Outputs:
--   library/PudimBasicsGl.lua                LuaLS annotations
--   luals-addon/PudimBasicsGl/library/...    the same file, inside the LuaLS addon
--   docs/api.md                              API reference
--   README.md, README.pt-br.md               tables between <!-- api:X --> markers

local script_dir = (arg and arg[0] or ""):match("^(.*)[/\\][^/\\]+$") or "scripts"
local apidoc = dofile(script_dir .. "/apidoc.lua")

local check = arg[1] == "--check"

-- CRLF (a Windows checkout) is read as LF; the outputs are written with LF
local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    return (s:gsub("\r\n", "\n"))
end

local function write(path, content)
    local f = assert(io.open(path, "wb"))
    f:write(content)
    f:close()
end

local api = apidoc.load("api")
local outputs = {}

local library = apidoc.render_library(api)
outputs[#outputs + 1] = { "library/PudimBasicsGl.lua", library }
outputs[#outputs + 1] = { "luals-addon/PudimBasicsGl/library/PudimBasicsGl.lua", library }
outputs[#outputs + 1] = { "docs/api.md", apidoc.render_markdown(api) }

for _, readme in ipairs({ { "README.md", "en" }, { "README.pt-br.md", "pt" } }) do
    local text = read(readme[1])
    if text then
        local result, count = apidoc.render_readme(api, text, readme[2])
        if count == 0 then
            io.stderr:write("warning: " .. readme[1] .. " has no <!-- api:X --> markers\n")
        end
        outputs[#outputs + 1] = { readme[1], result }
    end
end

local stale = 0
for _, o in ipairs(outputs) do
    local path, content = o[1], o[2]
    if read(path) ~= content then
        stale = stale + 1
        if check then
            print("out of date: " .. path)
        else
            write(path, content)
            print("wrote " .. path)
        end
    end
end

if check then
    if stale > 0 then
        print("run `lua scripts/gen_api.lua` to regenerate")
        os.exit(1)
    end
    print("generated API files are up to date")
elseif stale == 0 then
    print("nothing to do: every generated file is up to date")
end
