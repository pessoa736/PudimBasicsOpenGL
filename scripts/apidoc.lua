-- apidoc: turns the API description in api/*.lua into
--   * the LuaLS annotations (library/PudimBasicsGl.lua and the addon copy),
--   * the API reference (docs/api.md),
--   * the API tables of README.md and README.pt-br.md (between markers).
--
-- Used by scripts/gen_api.lua (writes / checks the files) and by
-- tests/test_api.lua (compares the description with the loaded module).
-- The format of api/*.lua is documented in api/README.md.

local M = {}

local ROOT_NAME = "PudimBasicsGl"

-- ── Loading ─────────────────────────────────────────────────────────────────

local function load_spec_file(path)
    local chunk, err = loadfile(path, "t", {})
    if not chunk then error("api: " .. err, 0) end
    local ok, spec = pcall(chunk)
    if not ok then error("api: " .. path .. ": " .. tostring(spec), 0) end
    if type(spec) ~= "table" then error("api: " .. path .. " must return a table", 0) end
    return spec
end

local function check_fn(where, f)
    assert(type(f.name) == "string", where .. ": function without a name")
    for _, p in ipairs(f.params or {}) do
        assert(type(p[1]) == "string" and type(p[2]) == "string",
            where .. "." .. f.name .. ": params are { name, type, description? }")
    end
    for _, r in ipairs(f.returns or {}) do
        assert(type(r[1]) == "string", where .. "." .. f.name .. ": returns are { type, name?, description? }")
    end
end

-- Load api/PudimBasicsGl.lua and every module it lists.
-- Returns { root = spec, modules = { spec, ... }, by_name = {...}, types = {...} }
function M.load(dir)
    dir = dir or "api"
    local api = { root = load_spec_file(dir .. "/" .. ROOT_NAME .. ".lua"), modules = {}, by_name = {} }
    api.root.name = ""
    for _, name in ipairs(api.root.modules or {}) do
        local spec = load_spec_file(dir .. "/" .. name .. ".lua")
        assert(spec.name == name, dir .. "/" .. name .. ".lua: name must be '" .. name .. "'")
        api.modules[#api.modules + 1] = spec
        api.by_name[name] = spec
    end

    -- Every class and alias name, for qualifying short names in types
    api.types = {}
    for _, spec in ipairs({ api.root, table.unpack(api.modules) }) do
        for _, c in ipairs(spec.classes or {}) do api.types[c.name] = true end
        for _, a in ipairs(spec.aliases or {}) do api.types[a.name] = true end
        for _, f in ipairs(spec.functions or {}) do check_fn("pb." .. spec.name, f) end
        for _, c in ipairs(spec.classes or {}) do
            for _, f in ipairs(c.methods or {}) do check_fn(c.name, f) end
        end
    end
    return api
end

-- ── Helpers ─────────────────────────────────────────────────────────────────

-- "Texture|nil" -> "PudimBasicsGl.Texture|nil". Names in api/ are written
-- short; the annotations use the qualified ones so they do not clash with
-- classes of the user's own code.
function M.qualify(api, t)
    if not t then return t end
    return (t:gsub("()([%a_][%w_%.]*)", function(pos, word)
        if pos > 1 and t:sub(pos - 1, pos - 1) == "." then return nil end
        if api.types[word] and not word:find("%.") then
            return ROOT_NAME .. "." .. word
        end
    end))
end

local function qualified(name)
    if name:find("%.") then return name end
    return ROOT_NAME .. "." .. name
end

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function split_lines(s)
    local out = {}
    for line in (s .. "\n"):gmatch("(.-)\n") do out[#out + 1] = line end
    return out
end

-- Prefix every line with "---"
local function comment(out, text)
    if not text or text == "" then return end
    for _, line in ipairs(split_lines(trim(text))) do
        out[#out + 1] = line == "" and "---" or ("---" .. line)
    end
end

local function param_name(p)
    return (p[1]:gsub("%?$", ""))
end

local function is_optional(p)
    return p[1]:sub(-1) == "?" or p[2]:sub(-1) == "?" or p[2]:match("|nil$") ~= nil
end

-- "create(width, height, title)" with optional params marked "?"
function M.signature(f, skip_first)
    local names = {}
    for i, p in ipairs(f.params or {}) do
        if not (skip_first and i == 1) then
            local n = param_name(p)
            if is_optional(p) then n = n .. "?" end
            names[#names + 1] = n
        end
    end
    return f.name .. "(" .. table.concat(names, ", ") .. ")"
end

-- First sentence of the doc, without markdown emphasis
local function first_sentence(text)
    if not text then return "" end
    local para = trim(text):match("^(.-)\n%s*\n") or trim(text)
    para = para:gsub("\n", " ")
    local sentence = para:match("^(.-%.)%s") or para
    return (sentence:gsub("%*%*(.-)%*%*", "%1"))
end

function M.summary(f, lang)
    if lang == "pt" and f.summary_pt then return f.summary_pt end
    return f.summary or first_sentence(f.doc)
end

-- Module functions that are also methods of a userdata class
-- (class.methods_from = "window": every pb.window function whose first
-- parameter is a Window).
function M.methods_of(api, class)
    local list = {}
    for _, f in ipairs(class.methods or {}) do list[#list + 1] = { fn = f } end
    if class.methods_from then
        local spec = api.by_name[class.methods_from]
        for _, f in ipairs(spec.functions or {}) do
            local first = f.params and f.params[1]
            if first and first[2]:gsub("%?$", "") == class.name then
                list[#list + 1] = { fn = f, from_module = true }
            end
        end
    end
    return list
end

local function each_module(api)
    local list = { api.root }
    for _, m in ipairs(api.modules) do list[#list + 1] = m end
    return ipairs(list)
end

local function module_path(spec)
    return spec.name == "" and ROOT_NAME or (ROOT_NAME .. "." .. spec.name)
end

-- Lua literal for a constant value (numbers keep their integer/float kind)
local function literal(v)
    if math.type(v) == "integer" then return tostring(v) end
    if type(v) == "number" then
        local s = string.format("%.17g", v)
        if not s:find("[%.eEn]") then s = s .. ".0" end
        return s
    end
    if type(v) == "string" then return string.format("%q", v) end
    if type(v) == "table" then
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        local order = { r = 1, g = 2, b = 3, a = 4, x = 1, y = 2, z = 3, w = 4 }
        table.sort(keys, function(a, b) return (order[a] or 9) < (order[b] or 9) or
            ((order[a] or 9) == (order[b] or 9) and tostring(a) < tostring(b)) end)
        local parts = {}
        for _, k in ipairs(keys) do parts[#parts + 1] = k .. " = " .. literal(v[k]) end
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    return tostring(v)
end
M.literal = literal

local function value_type(v)
    if math.type(v) == "integer" then return "integer" end
    return type(v)
end

-- ── LuaLS annotations ───────────────────────────────────────────────────────

local function emit_function(api, out, owner, f, opts)
    opts = opts or {}
    comment(out, f.doc or f.summary)
    if opts.note then
        if f.doc or f.summary then out[#out + 1] = "---" end
        comment(out, opts.note)
    end
    if f.example then
        out[#out + 1] = "---"
        out[#out + 1] = "---### Example"
        out[#out + 1] = "---```lua"
        for _, line in ipairs(split_lines(trim(f.example))) do out[#out + 1] = "---" .. line end
        out[#out + 1] = "---```"
    end
    if f.deprecated then out[#out + 1] = "---@deprecated " .. f.deprecated end
    local names = {}
    for i, p in ipairs(f.params or {}) do
        if not (opts.skip_first and i == 1) then
            local line = "---@param " .. p[1] .. " " .. M.qualify(api, p[2])
            if p[3] then line = line .. " " .. p[3] end
            out[#out + 1] = line
            names[#names + 1] = param_name(p)
        end
    end
    for _, r in ipairs(f.returns or {}) do
        local line = "---@return " .. M.qualify(api, r[1])
        if r[2] then line = line .. " " .. r[2] end
        if r[3] then line = line .. " " .. (r[2] and "" or "# ") .. r[3] end
        out[#out + 1] = line
    end
    if not opts.skip_first then
        for _, o in ipairs(f.overloads or {}) do out[#out + 1] = "---@overload " .. M.qualify(api, o) end
    end
    local sep = opts.method and ":" or "."
    out[#out + 1] = "function " .. owner .. sep .. f.name .. "(" .. table.concat(names, ", ") .. ") end"
    out[#out + 1] = ""
end

local function emit_alias(api, out, a)
    comment(out, a.doc)
    if a.values then
        out[#out + 1] = "---@alias " .. qualified(a.name)
        for _, v in ipairs(a.values) do
            out[#out + 1] = "---| " .. v[1] .. (v[2] and ("  # " .. v[2]) or "")
        end
    else
        out[#out + 1] = "---@alias " .. qualified(a.name) .. " " .. M.qualify(api, a.type)
    end
    out[#out + 1] = ""
end

local function emit_class(api, out, c)
    comment(out, c.doc)
    if c.example then
        out[#out + 1] = "---"
        out[#out + 1] = "---### Example"
        out[#out + 1] = "---```lua"
        for _, line in ipairs(split_lines(trim(c.example))) do out[#out + 1] = "---" .. line end
        out[#out + 1] = "---```"
    end
    out[#out + 1] = "---@class " .. (c.exact and "(exact) " or "") .. qualified(c.name) ..
        (c.parent and (" : " .. M.qualify(api, c.parent)) or "")
    for _, field in ipairs(c.fields or {}) do
        local line = "---@field " .. field[1] .. " " .. M.qualify(api, field[2])
        if field[3] then line = line .. " " .. field[3] end
        out[#out + 1] = line
    end
    for _, op in ipairs(c.operators or {}) do
        out[#out + 1] = "---@operator " .. op[1] .. (op[2] and ("(" .. M.qualify(api, op[2]) .. ")") or "") ..
            ": " .. M.qualify(api, op[3])
    end
    local methods = M.methods_of(api, c)
    if #methods == 0 then
        out[#out + 1] = ""
        return
    end
    out[#out + 1] = "local " .. c.name .. " = {}"
    out[#out + 1] = ""
    for _, m in ipairs(methods) do
        local note
        if m.from_module then
            local call = M.signature(m.fn):gsub("%?", "")
            note = "Same as `pb." .. c.methods_from .. "." .. call .. "`."
        end
        emit_function(api, out, c.name, m.fn, { method = true, skip_first = m.from_module, note = note })
    end
end

local function emit_constants(api, out, owner, list)
    for _, c in ipairs(list or {}) do
        if type(c) == "string" then
            out[#out + 1] = "-- " .. c
        else
            comment(out, c[3])
            if c.type then
                -- the hover shows the type, so spell out the value
                if c[3] then out[#out + 1] = "---" end
                out[#out + 1] = "---`" .. literal(c[2]) .. "`"
                out[#out + 1] = "---@type " .. M.qualify(api, c.type)
            end
            out[#out + 1] = owner .. "." .. c[1] .. " = " .. literal(c[2])
        end
    end
    if list and #list > 0 then out[#out + 1] = "" end
end

local BANNER = string.rep("-", 80)

function M.render_library(api)
    local root = api.root
    local out = {
        "---@meta " .. ROOT_NAME,
        "-- GENERATED FILE, do not edit: the source is api/*.lua.",
        "-- Regenerate with `lua scripts/gen_api.lua` (see api/README.md).",
        "",
    }
    for _, a in ipairs(root.aliases or {}) do emit_alias(api, out, a) end
    for _, c in ipairs(root.classes or {}) do emit_class(api, out, c) end

    comment(out, root.doc)
    out[#out + 1] = "---@class " .. ROOT_NAME
    for _, m in ipairs(api.modules) do
        out[#out + 1] = "---@field " .. m.name .. " " .. module_path(m) .. " " .. (m.summary or "")
    end
    for _, field in ipairs(root.fields or {}) do
        out[#out + 1] = "---@field " .. field[1] .. " " .. M.qualify(api, field[2]) .. (field[3] and (" " .. field[3]) or "")
    end
    out[#out + 1] = ROOT_NAME .. " = {}"
    out[#out + 1] = ""
    for _, f in ipairs(root.functions or {}) do emit_function(api, out, ROOT_NAME, f) end

    for _, m in ipairs(api.modules) do
        local path = module_path(m)
        out[#out + 1] = BANNER
        out[#out + 1] = "-- pb." .. m.name .. ": " .. (m.summary or "")
        out[#out + 1] = BANNER
        out[#out + 1] = ""
        for _, a in ipairs(m.aliases or {}) do emit_alias(api, out, a) end
        for _, c in ipairs(m.classes or {}) do emit_class(api, out, c) end
        comment(out, m.doc or m.summary)
        out[#out + 1] = "---@class " .. path
        out[#out + 1] = path .. " = {}"
        out[#out + 1] = ""
        emit_constants(api, out, path, m.constants)
        for _, t in ipairs(m.tables or {}) do
            comment(out, t.doc)
            out[#out + 1] = "---@class " .. path .. "." .. t.name
            out[#out + 1] = path .. "." .. t.name .. " = {}"
            out[#out + 1] = ""
            emit_constants(api, out, path .. "." .. t.name, t.constants)
        end
        for _, f in ipairs(m.functions or {}) do emit_function(api, out, path, f) end
    end

    if root.legacy_aliases and #root.legacy_aliases > 0 then
        out[#out + 1] = BANNER
        out[#out + 1] = "-- Short names of the types, kept for code annotated before 1.3"
        out[#out + 1] = BANNER
        out[#out + 1] = ""
        for _, name in ipairs(root.legacy_aliases) do
            out[#out + 1] = "---@alias " .. name .. " " .. qualified(name)
        end
        out[#out + 1] = ""
    end
    out[#out + 1] = "return " .. ROOT_NAME
    return table.concat(out, "\n") .. "\n"
end

-- ── Markdown reference ──────────────────────────────────────────────────────

local function md_cell(s)
    if not s then return "" end
    return (s:gsub("\n", " "):gsub("\\|", "|"):gsub("|", "\\|"))
end

local function md_code(s)
    return "`" .. s:gsub("|", "\\|") .. "`"
end

-- GitHub-style anchor of a heading
local function anchor(text)
    return (text:lower():gsub("[^%w%s_-]", ""):gsub("%s", "-"))
end

local function md_function(api, out, display, f, skip_first)
    out[#out + 1] = "#### `" .. display .. "`"
    out[#out + 1] = ""
    if f.deprecated then
        out[#out + 1] = "> **Deprecated:** " .. f.deprecated
        out[#out + 1] = ""
    end
    if f.doc or f.summary then
        out[#out + 1] = trim(f.doc or f.summary)
        out[#out + 1] = ""
    end
    local params = {}
    for i, p in ipairs(f.params or {}) do
        if not (skip_first and i == 1) then params[#params + 1] = p end
    end
    if #params > 0 then
        out[#out + 1] = "| Parameter | Type | Description |"
        out[#out + 1] = "|---|---|---|"
        for _, p in ipairs(params) do
            out[#out + 1] = "| `" .. param_name(p) .. (is_optional(p) and "?" or "") .. "` | " .. md_code(p[2]:gsub("%?$", "")) ..
                " | " .. md_cell(p[3]) .. " |"
        end
        out[#out + 1] = ""
    end
    if f.returns and #f.returns > 0 then
        out[#out + 1] = "| Returns | Description |"
        out[#out + 1] = "|---|---|"
        for _, r in ipairs(f.returns) do
            out[#out + 1] = "| " .. md_code(r[1]) .. (r[2] and (" `" .. r[2] .. "`") or "") .. " | " .. md_cell(r[3]) .. " |"
        end
        out[#out + 1] = ""
    end
    for _, o in ipairs(f.overloads or {}) do
        -- `fun(self: ...)` overloads only tolerate `pb.module:fn()`: not worth listing
        if not skip_first and not o:match("^fun%(self:") then
            out[#out + 1] = "Also: `" .. o .. "`"
            out[#out + 1] = ""
        end
    end
    if f.example then
        out[#out + 1] = "```lua"
        out[#out + 1] = trim(f.example)
        out[#out + 1] = "```"
        out[#out + 1] = ""
    end
end

local function md_class(api, out, c)
    out[#out + 1] = "### " .. c.name
    out[#out + 1] = ""
    if c.doc then
        out[#out + 1] = trim(c.doc)
        out[#out + 1] = ""
    end
    if c.example then
        out[#out + 1] = "```lua"
        out[#out + 1] = trim(c.example)
        out[#out + 1] = "```"
        out[#out + 1] = ""
    end
    if c.fields and #c.fields > 0 then
        out[#out + 1] = "| Field | Type | Description |"
        out[#out + 1] = "|---|---|---|"
        for _, field in ipairs(c.fields) do
            out[#out + 1] = "| `" .. field[1] .. "` | " .. md_code(field[2]) .. " | " .. md_cell(field[3]) .. " |"
        end
        out[#out + 1] = ""
    end
    if c.operators and #c.operators > 0 then
        out[#out + 1] = "| Operator | Operand | Result |"
        out[#out + 1] = "|---|---|---|"
        for _, op in ipairs(c.operators) do
            out[#out + 1] = "| `" .. op[1] .. "` | " .. (op[2] and md_code(op[2]) or "") .. " | " .. md_code(op[3]) .. " |"
        end
        out[#out + 1] = ""
    end
    local inst = c.instance or c.name:lower()
    for _, m in ipairs(M.methods_of(api, c)) do
        if m.from_module then
            -- documented once, with the module function
            goto continue
        end
        md_function(api, out, inst .. ":" .. M.signature(m.fn), m.fn)
        ::continue::
    end
    if c.methods_from then
        out[#out + 1] = "Every `pb." .. c.methods_from .. "` function that takes a " .. c.name ..
            " as its first argument is also a method: `" .. inst .. ":" .. "swap_buffers()` is `pb." ..
            c.methods_from .. ".swap_buffers(" .. inst .. ")`."
        out[#out + 1] = ""
    end
end

local function md_alias(out, a)
    out[#out + 1] = "### " .. a.name
    out[#out + 1] = ""
    if a.doc then
        out[#out + 1] = trim(a.doc)
        out[#out + 1] = ""
    end
    if a.values then
        out[#out + 1] = "| Value | Meaning |"
        out[#out + 1] = "|---|---|"
        for _, v in ipairs(a.values) do out[#out + 1] = "| " .. md_code(v[1]) .. " | " .. md_cell(v[2]) .. " |" end
    else
        out[#out + 1] = "`" .. a.type .. "`"
    end
    out[#out + 1] = ""
end

local function md_constants(out, prefix, list)
    if not list or #list == 0 then return end
    local open = false
    for _, c in ipairs(list) do
        if type(c) == "string" then
            if open then out[#out + 1] = "" end
            out[#out + 1] = "**" .. c .. "**"
            out[#out + 1] = ""
            open = false
        else
            if not open then
                out[#out + 1] = "| Name | Value | Description |"
                out[#out + 1] = "|---|---|---|"
                open = true
            end
            out[#out + 1] = "| `" .. prefix .. c[1] .. "` | `" .. literal(c[2]) .. "` | " .. md_cell(c[3]) .. " |"
        end
    end
    out[#out + 1] = ""
end

function M.render_markdown(api)
    local out = {
        "# PudimBasicsGl API reference",
        "",
        "<!-- GENERATED FILE, do not edit: the source is api/*.lua (lua scripts/gen_api.lua). -->",
        "",
        "Every function, method, type and constant of the module, generated from the same",
        "description as the editor annotations (`library/PudimBasicsGl.lua`). `pb` is",
        "`require(\"PudimBasicsGl\")`.",
        "",
        "## Contents",
        "",
    }
    for _, m in each_module(api) do
        local title = m.name == "" and "pb" or ("pb." .. m.name)
        out[#out + 1] = "- [" .. title .. "](#" .. anchor(title) .. ")" .. (m.summary and (": " .. m.summary) or "")
    end
    out[#out + 1] = ""

    for _, m in each_module(api) do
        local title = m.name == "" and "pb" or ("pb." .. m.name)
        local prefix = m.name == "" and "pb." or ("pb." .. m.name .. ".")
        out[#out + 1] = "## " .. title
        out[#out + 1] = ""
        if m.doc or m.summary then
            out[#out + 1] = trim(m.doc or m.summary)
            out[#out + 1] = ""
        end
        for _, field in ipairs(m.fields or {}) do
            out[#out + 1] = "- `" .. prefix .. field[1] .. "` (`" .. field[2] .. "`): " .. (field[3] or "")
        end
        if m.fields then out[#out + 1] = "" end
        for _, f in ipairs(m.functions or {}) do
            md_function(api, out, prefix .. M.signature(f), f)
        end
        md_constants(out, prefix, m.constants)
        for _, t in ipairs(m.tables or {}) do
            out[#out + 1] = "#### `" .. prefix .. t.name .. "`"
            out[#out + 1] = ""
            if t.doc then out[#out + 1] = trim(t.doc); out[#out + 1] = "" end
            md_constants(out, prefix .. t.name .. ".", t.constants)
        end
        for _, c in ipairs(m.classes or {}) do md_class(api, out, c) end
        for _, a in ipairs(m.aliases or {}) do md_alias(out, a) end
    end
    return table.concat(out, "\n")
end

-- ── README tables ───────────────────────────────────────────────────────────

local HEADERS = {
    en = { fn = "| Function | Description |", method = "| Method | Description |" },
    pt = { fn = "| Função | Descrição |", method = "| Método | Descrição |" },
}

-- The table for one marker: a module name ("window") or a class ("Texture")
function M.readme_table(api, key, lang)
    local rows = {}
    local spec = api.by_name[key] or (key == "pb" and api.root)
    if spec then
        rows[#rows + 1] = HEADERS[lang].fn
        rows[#rows + 1] = "|---|---|"
        for _, f in ipairs(spec.functions or {}) do
            rows[#rows + 1] = "| `" .. M.signature(f):gsub("|", "\\|") .. "` | " .. md_cell(M.summary(f, lang)) .. " |"
        end
        return table.concat(rows, "\n")
    end
    for _, m in each_module(api) do
        for _, c in ipairs(m.classes or {}) do
            if c.name == key then
                rows[#rows + 1] = HEADERS[lang].method
                rows[#rows + 1] = "|---|---|"
                local inst = c.instance or c.name:lower()
                for _, me in ipairs(M.methods_of(api, c)) do
                    if not me.from_module then
                        rows[#rows + 1] = "| `" .. inst .. ":" .. M.signature(me.fn) .. "` | " ..
                            md_cell(M.summary(me.fn, lang)) .. " |"
                    end
                end
                return table.concat(rows, "\n")
            end
        end
    end
    error("README marker 'api:" .. key .. "' names no module or class", 0)
end

-- Replace every <!-- api:KEY --> ... <!-- /api:KEY --> region
function M.render_readme(api, text, lang)
    local count = 0
    local result = text:gsub("(<!%-%- api:([%w_]+) %-%->)\n.-\n(<!%-%- /api:%2 %-%->)", function(open, key, close)
        count = count + 1
        return open .. "\n" .. M.readme_table(api, key, lang) .. "\n" .. close
    end)
    return result, count
end

return M
