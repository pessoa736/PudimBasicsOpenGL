-- Test runner: runs every tests/test_*.lua in its own Lua process.
--
-- Usage (from the repository root, after building the module):
--   lua tests/run.lua            -- all tests
--   lua tests/run.lua render     -- only files whose name contains "render"
--
-- Set PB_TEST_NO_WINDOW=1 to skip tests that need an OpenGL window.
-- Each file runs in a separate process so a crash in one file is reported
-- as a failure of that file instead of aborting the whole run.

local is_windows = package.config:sub(1, 1) == "\\"
local filter = arg[1]

-- Interpreter used to run this script (lowest negative arg index)
local lua = "lua"
do
    local i = -1
    while arg[i] do
        lua = arg[i]
        i = i - 1
    end
end

local function list_tests()
    local cmd = is_windows and 'dir /b "tests\\test_*.lua" 2>nul' or 'ls -1 tests/test_*.lua 2>/dev/null'
    local files = {}
    local p = io.popen(cmd)
    if p then
        for line in p:lines() do
            local name = line:match("([^/\\]+)$")
            if name and name:match("^test_.*%.lua$") then
                files[#files + 1] = "tests/" .. name
            end
        end
        p:close()
    end
    table.sort(files)
    return files
end

local function quote(s)
    return '"' .. s .. '"'
end

local function run(file)
    local cmd = quote(lua) .. " " .. quote(file)
    if is_windows then cmd = '"' .. cmd .. '"' end  -- cmd.exe strips outer quotes
    local ok, how, code = os.execute(cmd)
    if type(ok) == "number" then  -- Lua 5.1 style
        code = ok
    elseif ok then
        code = 0
    elseif how == "signal" then
        code = 128 + (code or 0)
    end
    return code or 1
end

local files = list_tests()
if #files == 0 then
    print("No tests found (run from the repository root)")
    os.exit(1)
end

local passed, failed, skipped = {}, {}, {}
for _, file in ipairs(files) do
    if not filter or file:find(filter, 1, true) then
        print("\n== " .. file .. " ==")
        local code = run(file)
        if code == 0 then
            passed[#passed + 1] = file
        elseif code == 77 then
            skipped[#skipped + 1] = file
        else
            failed[#failed + 1] = file .. " (exit " .. tostring(code) .. ")"
        end
    end
end

print(string.format("\n%d passed, %d failed, %d skipped", #passed, #failed, #skipped))
for _, f in ipairs(skipped) do print("  skipped: " .. f) end
for _, f in ipairs(failed) do print("  FAILED: " .. f) end
os.exit(#failed == 0 and 0 or 1)
