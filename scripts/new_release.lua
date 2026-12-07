-- Prepare a release rockspec from the development rockspec.
--
-- Usage (from the repository root):
--   lua scripts/new_release.lua 1.1.0-1
--
-- Versions follow SemVer plus a LuaRocks revision: MAJOR.MINOR.PATCH-REVISION.
-- Bump MAJOR/MINOR/PATCH for code changes; bump only REVISION when just the
-- rockspec changes (e.g. a packaging fix), keeping the same code version.
--
-- Steps performed:
--   0. checks that PB_VERSION in src/main.c (PudimBasicsGl.VERSION) matches
--   1. checks that CHANGELOG.md has a "## [MAJOR.MINOR.PATCH]" section
--   2. writes rockspecs/pudimbasicsgl-<version>.rockspec from the scm rockspec,
--      pointing at the git tag v<version> and embedding the changelog section
-- Then commit, tag and push; .github/workflows/release.yml does the rest.

local version = arg[1]
local function die(msg)
    io.stderr:write("error: " .. msg .. "\n")
    os.exit(1)
end

if not version or not version:match("^%d+%.%d+%.%d+%-%d+$") then
    die("usage: lua scripts/new_release.lua MAJOR.MINOR.PATCH-REVISION (e.g. 1.1.0-1)")
end
local semver = version:match("^(.-)%-%d+$")

local function read(path)
    local f = io.open(path, "rb")
    if not f then die("cannot read " .. path .. " (run from the repository root)") end
    local s = f:read("a")
    f:close()
    return s
end

-- 0. Version compiled into the module
local main_c = read("src/main.c")
local compiled = main_c:match('#define PB_VERSION "([^"]+)"')
if compiled ~= semver then
    die("src/main.c has PB_VERSION \"" .. tostring(compiled) .. "\" but you are releasing " .. semver
        .. ": update PB_VERSION first.")
end

-- 1. Changelog section
local changelog = read("CHANGELOG.md")
local escaped = semver:gsub("%.", "%%.")
local start = changelog:find("\n## %[" .. escaped .. "%]")
if not start then
    die("CHANGELOG.md has no '## [" .. semver .. "]' section. Rename '## [Unreleased]' to "
        .. "'## [" .. semver .. "] - YYYY-MM-DD' first.")
end
local body_start = changelog:find("\n", start + 1) + 1
local next_section = changelog:find("\n## %[", body_start) or (#changelog + 1)
local notes = changelog:sub(body_start, next_section - 1):gsub("^%s+", ""):gsub("%s+$", "")
if notes == "" then die("the CHANGELOG section for " .. semver .. " is empty") end
if notes:find("%]%]") then die("CHANGELOG section contains ']]', which breaks the rockspec string") end

-- 2. Rockspec
local out_path = "rockspecs/pudimbasicsgl-" .. version .. ".rockspec"
if io.open(out_path, "r") then die(out_path .. " already exists") end

local spec = read("rockspecs/pudimbasicsgl-scm-1.rockspec")
spec = spec:gsub("^%-%-.-\nrockspec_format", "rockspec_format")   -- drop the dev header comment

local function replace(pattern, repl, what)
    local new, n = spec:gsub(pattern, function() return repl end, 1)
    if n ~= 1 then die("could not update " .. what .. " in the scm rockspec") end
    spec = new
end

replace('version = "scm%-1"', 'version = "' .. version .. '"', "version")
replace("source = %b{}", ([[source = {
    url = "https://github.com/pessoa736/PudimBasicsOpenGL/archive/refs/tags/v%s.tar.gz",
    tag = "v%s",
    dir = "PudimBasicsOpenGL-%s"
}]]):format(version, version, version), "source")
local indented = ("        " .. notes:gsub("\n", "\n        ")):gsub("\n%s+\n", "\n\n")
replace("detailed = %[%[.-%]%]", ([[detailed = [[
        A minimal 2D graphics library for Lua using OpenGL.

        Changes in %s:
%s
    ]]):format(semver, indented) .. "]]", "description")

local f = assert(io.open(out_path, "wb"))
f:write(spec)
f:close()

print("Created " .. out_path)
print([[

Next steps:
  luarocks lint ]] .. out_path .. [[

  git add CHANGELOG.md ]] .. out_path .. [[

  git commit -m "chore: release ]] .. version .. [["
  git tag v]] .. version .. [[

  git push origin master v]] .. version .. [[


The release workflow then builds and tests the tag, packs the .src.rock,
creates the GitHub release and uploads to LuaRocks (if LUAROCKS_API_KEY is set).]])
