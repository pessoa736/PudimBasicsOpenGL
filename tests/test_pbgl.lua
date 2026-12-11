-- bin/pbgl: version, new, run, show-examples (no window needed)
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

if package.config:sub(1, 1) == "\\" then
    print("  SKIP: shell quoting in this test is POSIX-only")
    os.exit(T.SKIP_CODE)
end

local function q(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
local repo = io.popen("pwd"):read("l")
local lua = arg[-1] or "lua"
local env = "LUA_CPATH=" .. q(repo .. "/?.so;;") .. " "
local function pbgl(args, cwd)
    local cmd = (cwd and ("cd " .. q(cwd) .. " && ") or "") .. env .. q(lua) .. " " .. q(repo .. "/bin/pbgl")
        .. " " .. args .. " 2>&1"
    local p = io.popen(cmd)
    local out = p:read("a")
    local ok, _, code = p:close()
    return out, ok and 0 or code
end

local tmp = os.tmpname()
os.remove(tmp)
pb.studio.make_dir(tmp)

local out, code = pbgl("version")
T.check("version prints PudimBasicsGl.VERSION", out:find(pb.VERSION, 1, true) and code == 0, out)
T.check("VERSION looks like semver", pb.VERSION:match("^%d+%.%d+%.%d+$") ~= nil)

out, code = pbgl("new jogo", tmp)
T.check("new: exit 0", code == 0, out)
for _, f in ipairs({ "main.lua", "game.lua", "assets", ".gitignore" }) do
    T.check("new creates " .. f, pb.studio.exists(tmp .. "/jogo/" .. f))
end
local main = io.open(tmp .. "/jogo/main.lua"):read("a")
T.check("template is valid Lua", load(main) ~= nil)
T.check("template mentions the project name", main:find("jogo", 1, true) ~= nil)
T.check("game template is valid Lua", loadfile(tmp .. "/jogo/game.lua") ~= nil)
local luarc = io.open(tmp .. "/jogo/.luarc.json")
local luarc_text = luarc and luarc:read("a") or ""
if luarc then luarc:close() end
T.check(".luarc.json points at the LuaLS addon annotations",
    luarc_text:find("luals-addon/PudimBasicsGl/library", 1, true) ~= nil, luarc_text)

out, code = pbgl("new jogo", tmp)
T.check("new refuses a non-empty directory", code ~= 0 and out:find("not empty"), out)
out, code = pbgl("new", tmp)
T.check("new without a name shows usage", code ~= 0 and out:find("usage"), out)

local hello = io.open(tmp .. "/jogo/hello.lua", "w")
hello:write('local f = io.open("ran.txt", "w") f:write("yes") f:close() os.exit(7)')
hello:close()
out, code = pbgl("run jogo/hello.lua", tmp)
T.check("run forwards the exit code", code == 7, tostring(code) .. " " .. out)
T.check("run uses the script's directory as cwd", pb.studio.exists(tmp .. "/jogo/ran.txt"))

out, code = pbgl("run nowhere", tmp)
T.check("run on a missing path fails", code ~= 0 and out:find("not found"), out)
out, code = pbgl("frobnicate")
T.check("unknown command fails with help", code ~= 0 and out:find("Usage"), out)

out, code = pbgl("show-examples", tmp)
T.check("show-examples copies the demos", code == 0 and pb.studio.exists(tmp .. "/demos/main.lua"), out)

os.execute("rm -rf " .. q(tmp))
T.finish()
