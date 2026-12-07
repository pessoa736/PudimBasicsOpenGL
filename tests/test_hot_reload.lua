-- studio.make_dir / exists / watch and shader:reload (hot reload helpers)
local T = dofile("tests/helper.lua")
local pb = T.require_pb()
local S = pb.studio

local base = os.tmpname()
os.remove(base)
local root = base .. "_pbgl_test"

local function write(path, text)
    local f = assert(io.open(path, "wb"))
    f:write(text)
    f:close()
end

-- ── make_dir / exists ──────────────────────────────────────────────────────
T.check("exists: missing", S.exists(root) == false)
T.check("make_dir creates parents", S.make_dir(root .. "/a/b/c") == true)
local ok, kind = S.exists(root .. "/a/b/c")
T.check("exists: directory", ok and kind == "directory")
T.check("make_dir on an existing dir is ok", S.make_dir(root .. "/a/b") == true)
write(root .. "/file.txt", "x")
ok, kind = S.exists(root .. "/file.txt")
T.check("exists: file", ok and kind == "file")
local r, err = S.make_dir(root .. "/file.txt")
T.check("make_dir over a file fails", r == nil and err:find("file"), err)
T.check("make_dir with trailing slash", S.make_dir(root .. "/d/") == true and S.exists(root .. "/d"))

-- ── watch ──────────────────────────────────────────────────────────────────
local dir = root .. "/watched"
S.make_dir(dir)
write(dir .. "/one.lua", "return 1")
write(root .. "/single.txt", "a")

local w = S.watch({ dir, root .. "/single.txt" })
T.check("nothing changed right after watch", #w:poll() == 0)

-- mtime resolution can be coarse on some filesystems: also change the size
write(dir .. "/one.lua", "return 22")
local changed = w:poll()
T.check("modified file reported", #changed == 1 and changed[1]:find("one.lua", 1, true), table.concat(changed, ","))
T.check("reported only once", #w:poll() == 0)

write(dir .. "/two.lua", "return 2")
changed = w:poll()
T.check("new file in a watched dir reported", #changed == 1 and changed[1]:find("two.lua", 1, true))

os.remove(dir .. "/one.lua")
changed = w:poll()
T.check("deleted file reported", #changed == 1 and changed[1]:find("one.lua", 1, true))

write(root .. "/single.txt", "abc")
changed = w:poll()
T.check("watched single file reported", #changed == 1 and changed[1]:find("single.txt", 1, true))

local w2 = S.watch(root .. "/single.txt")
T.check("watch accepts a single path", #w2:poll() == 0)
write(root .. "/other.txt", "1")
w2:add(root .. "/other.txt")
T.check("add() does not report the new path", #w2:poll() == 0)
write(root .. "/other.txt", "12")
T.check("added path is watched", #w2:poll() == 1)

-- ── shader:reload ──────────────────────────────────────────────────────────
if not T.no_window then
    local win = T.window(pb, 32, 32, "reload")
    local vs = root .. "/s.vert"
    local fs = root .. "/s.frag"
    local VS = [[#version 330 core
layout(location=0) in vec2 aPos; layout(location=1) in vec4 aColor;
uniform mat4 projection; void main(){ gl_Position = projection * vec4(aPos,0,1); }]]
    local function frag(r, g, b)
        return ("#version 330 core\nout vec4 c; void main(){ c = vec4(%s,%s,%s,1); }"):format(r, g, b)
    end
    write(vs, VS)
    write(fs, frag("1.0", "0.0", "0.0"))
    local sh = assert(pb.shader.load(vs, fs))
    local function color()
        pb.renderer.clear(0, 0, 0, 1)
        pb.renderer.begin(32, 32)
        sh:use()
        pb.renderer.rect_filled(0, 0, 32, 32, 1, 1, 1, 1)
        pb.renderer.finish()
        sh:unuse()
        local fw, fh = pb.window.get_framebuffer_size(win)
        return pb.renderer.read_pixel(fw // 2, fh // 2, fh)
    end
    local rr, gg = color()
    T.check("loaded shader draws red", rr > 200 and gg < 50)
    T.check("reload_if_changed: unchanged -> false", sh:reload_if_changed() == false)

    write(fs, frag("0.0", "1.0", "0.00"))
    T.check("reload_if_changed: changed -> true", sh:reload_if_changed() == true)
    rr, gg = color()
    T.check("reloaded shader draws green", gg > 200 and rr < 50)

    write(fs, "#version 330 core\nvoid main(){ broken }  ")
    local res, rerr = sh:reload_if_changed()
    T.check("broken edit -> nil, compiler log", res == nil and rerr:find("fragment"), rerr)
    T.check("broken edit reported only once", sh:reload_if_changed() == false)
    rr, gg = color()
    T.check("old program kept after a failed reload", gg > 200)

    T.check("explicit reload reports the error", select(2, sh:reload()) ~= nil)
    local made = pb.shader.create(VS, frag("1", "1", "1"))
    local mr, merr = made:reload()
    T.check("reload of a created shader fails clearly", mr == nil and merr:find("not loaded from files"), merr)
    pb.window.destroy(win)
else
    print("  SKIP: shader reload needs a window")
end

-- cleanup
local function rmtree(p)
    local okp, k = S.exists(p)
    if not okp then return end
    if k == "directory" then
        for _, name in ipairs(S.list_dir(p)) do rmtree(p .. "/" .. name) end
    end
    if not os.remove(p) and k == "directory" and package.config:sub(1, 1) == "\\" then
        os.execute('rmdir "' .. p:gsub("/", "\\") .. '"')  -- os.remove can't delete directories on Windows
    end
end
rmtree(root)
T.check("cleanup", not S.exists(root))
T.finish()
