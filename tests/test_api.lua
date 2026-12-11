-- The API description (api/*.lua) matches the compiled module, and every
-- file generated from it is up to date. Needs no window.
local T = dofile("tests/helper.lua")
local pb = T.require_pb()
local apidoc = dofile("scripts/apidoc.lua")

local api = apidoc.load("api")

local function set_of(list, key)
    local s = {}
    for _, item in ipairs(list or {}) do
        if type(item) == "table" then s[key and item[key] or item[1]] = true end
    end
    return s
end

local function sorted_keys(t)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys)
    return keys
end

local function compare(where, documented, actual)
    local missing, extra = {}, {}
    for _, k in ipairs(sorted_keys(actual)) do
        if not documented[k] then missing[#missing + 1] = k end
    end
    for _, k in ipairs(sorted_keys(documented)) do
        if not actual[k] then extra[#extra + 1] = k end
    end
    T.check(where .. ": everything in C is described in api/", #missing == 0,
        "not described: " .. table.concat(missing, ", "))
    T.check(where .. ": everything described exists in C", #extra == 0,
        "not in the module: " .. table.concat(extra, ", "))
end

local function same_value(a, b)
    if type(a) == "number" and type(b) == "number" then
        return math.abs(a - b) <= 1e-6 * math.max(1, math.abs(a))
    end
    if type(a) == "table" and type(b) == "table" then
        for k, v in pairs(a) do if not same_value(v, b[k]) then return false end end
        for k in pairs(b) do if a[k] == nil then return false end end
        return true
    end
    return a == b
end

local function check_constants(where, list, actual)
    for _, c in ipairs(list or {}) do
        if type(c) == "table" then
            T.check(where .. "." .. c[1] .. " = " .. apidoc.literal(c[2]), same_value(c[2], actual[c[1]]),
                "module has " .. tostring(actual[c[1]]))
        end
    end
end

-- ── The module table ────────────────────────────────────────────────────────

do
    local documented = set_of(api.root.functions, "name")
    for _, m in ipairs(api.modules) do documented[m.name] = true end
    for name in pairs(set_of(api.root.fields)) do documented[name] = true end
    local actual = {}
    for k in pairs(pb) do actual[k] = true end
    compare("pb", documented, actual)
    T.check("pb.VERSION looks like MAJOR.MINOR.PATCH", tostring(pb.VERSION):match("^%d+%.%d+%.%d+$") ~= nil)
end

-- ── Every module ────────────────────────────────────────────────────────────

for _, m in ipairs(api.modules) do
    local where = "pb." .. m.name
    local module = pb[m.name]
    T.check(where .. " exists", type(module) == "table")
    if type(module) == "table" then
        local documented, actual = {}, {}
        for _, f in ipairs(m.functions or {}) do documented[f.name] = "function" end
        for name in pairs(set_of(m.constants)) do documented[name] = "value" end
        for _, t in ipairs(m.tables or {}) do documented[t.name] = "value" end
        for k, v in pairs(module) do actual[k] = type(v) == "function" and "function" or "value" end
        compare(where, documented, actual)
        local wrong = {}
        for _, k in ipairs(sorted_keys(documented)) do
            if actual[k] and actual[k] ~= documented[k] then wrong[#wrong + 1] = k end
        end
        T.check(where .. ": functions and constants are described as such", #wrong == 0, table.concat(wrong, ", "))
        check_constants(where, m.constants, module)
        for _, t in ipairs(m.tables or {}) do
            local inner = {}
            for k in pairs(module[t.name] or {}) do inner[k] = true end
            compare(where .. "." .. t.name, set_of(t.constants), inner)
            check_constants(where .. "." .. t.name, t.constants, module[t.name] or {})
        end
    end
end

-- ── Methods of the objects (read from the metatables, no window needed) ────

local registry = debug.getregistry()
for _, m in ipairs({ api.root, table.unpack(api.modules) }) do
    for _, c in ipairs(m.classes or {}) do
        if c.metatable then
            local mt = registry[c.metatable]
            -- __index may be a function (Vec reads v.x); then the methods
            -- table is kept as __methods
            local methods = type(mt) == "table" and (type(mt.__index) == "table" and mt.__index or mt.__methods)
            T.check(c.name .. ": metatable " .. c.metatable .. " exists", type(methods) == "table")
            if type(methods) == "table" then
                local actual = {}
                for k, v in pairs(methods) do
                    if type(v) == "function" and not k:match("^__") then actual[k] = true end
                end
                local documented = {}
                for _, me in ipairs(apidoc.methods_of(api, c)) do documented[me.fn.name] = true end
                if c.methods_from then
                    -- the methods table is the module table: every module
                    -- function is reachable, the documented ones take the object
                    for _, f in ipairs(api.by_name[c.methods_from].functions) do documented[f.name] = true end
                end
                compare(c.name .. " methods", documented, actual)
                T.check(c.name .. ": tostring shows the contents", type(mt.__tostring) == "function")
            end
        end
    end
end

-- ── Completeness of the description ────────────────────────────────────────

do
    local without = {}
    local function need(where, f)
        if not f.summary_pt then without[#without + 1] = where .. f.name end
        if not (f.doc or f.summary) then without[#without + 1] = where .. f.name .. " (doc)" end
    end
    for _, m in ipairs({ api.root, table.unpack(api.modules) }) do
        for _, f in ipairs(m.functions or {}) do need("pb." .. (m.name ~= "" and (m.name .. ".") or ""), f) end
        for _, c in ipairs(m.classes or {}) do
            for _, f in ipairs(c.methods or {}) do need(c.name .. ":", f) end
        end
    end
    T.check("every function has a description and summary_pt", #without == 0, table.concat(without, ", "))
end

-- ── Generated files are up to date ─────────────────────────────────────────

-- Line endings are normalized: a Windows checkout may have CRLF files
local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    return (s:gsub("\r\n", "\n"))
end

do
    local library = apidoc.render_library(api)
    T.check("library/PudimBasicsGl.lua is up to date (lua scripts/gen_api.lua)", read("library/PudimBasicsGl.lua") == library)
    T.check("luals-addon/PudimBasicsGl/library/PudimBasicsGl.lua is up to date", read("luals-addon/PudimBasicsGl/library/PudimBasicsGl.lua") == library)
    T.check("docs/api.md is up to date", read("docs/api.md") == apidoc.render_markdown(api))
    for _, readme in ipairs({ { "README.md", "en" }, { "README.pt-br.md", "pt" } }) do
        local text = read(readme[1])
        local rendered, count = apidoc.render_readme(api, text, readme[2])
        T.check(readme[1] .. " has generated API tables", count > 0)
        T.check(readme[1] .. " API tables are up to date", rendered == text)
    end
    local ok, parsed = pcall(load, library, "=library", "t", {})
    T.check("generated annotations are valid Lua", ok and parsed ~= nil)
end

-- The Lua code embedded in the module matches its source
do
    local lua = "lua"
    local i = -1
    while arg[i] do lua = arg[i]; i = i - 1 end
    local is_windows = package.config:sub(1, 1) == "\\"
    local cmd = '"' .. lua .. '" scripts/embed_lua.lua --check src/lua/run.lua src/lua/run_lua.h pb_run_lua'
    if is_windows then cmd = '"' .. cmd .. '"' end
    T.check("src/lua/run_lua.h is up to date (make)", os.execute(cmd) == true)
end

-- ── Docs and examples only use functions that exist ────────────────────────

do
    local known = { [""] = {} }
    for _, f in ipairs(api.root.functions) do known[""][f.name] = true end
    for _, field in ipairs(api.root.fields or {}) do known[""][field[1]] = true end
    for _, m in ipairs(api.modules) do
        known[""][m.name] = true
        local names = set_of(m.functions, "name")
        for k in pairs(set_of(m.constants)) do names[k] = true end
        for _, t in ipairs(m.tables or {}) do names[t.name] = true end
        known[m.name] = names
    end

    local files = { "README.md", "README.pt-br.md", "docs/forAgents/agent-guide.md", "bin/pbgl" }
    local p = io.popen(package.config:sub(1, 1) == "\\" and 'dir /b "examples\\*.lua"' or "ls examples/*.lua")
    if p then
        for line in p:lines() do
            files[#files + 1] = "examples/" .. line:match("([^/\\]+)$")
        end
        p:close()
    end

    local unknown = {}
    for _, file in ipairs(files) do
        -- lines showing a mistake on purpose say WRONG
        local text = (read(file) or ""):gsub("[^\n]*WRONG[^\n]*", "")
        for prefix, a, b in text:gmatch("(%f[%w_]pb)%.([%a_][%w_]*)%.?([%a_]?[%w_]*)") do
            local ok
            if known[a] then
                ok = b == "" or known[a][b]
            else
                ok = known[""][a]
            end
            if not ok then unknown[#unknown + 1] = file .. ": " .. prefix .. "." .. a .. (b ~= "" and ("." .. b) or "") end
        end
    end
    T.check("docs and examples only reference existing functions", #unknown == 0, table.concat(unknown, "; "))
end

T.finish()
