# api/: the source of the API documentation

The files in this folder describe every function, method, type and constant
of the module. Everything below is **generated** from them, so edit here and
regenerate instead of editing the outputs:

| Output | What it is |
|---|---|
| `library/PudimBasicsGl.lua` | LuaLS annotations (autocomplete, hover, type checking) |
| `luals-addon/PudimBasicsGl/library/PudimBasicsGl.lua` | the same file, inside the LuaLS addon |
| `docs/api.md` | the full API reference |
| `README.md`, `README.pt-br.md` | the tables between `<!-- api:X -->` and `<!-- /api:X -->` |

```sh
lua scripts/gen_api.lua           # regenerate
lua scripts/gen_api.lua --check   # fail if a generated file is out of date (CI)
```

`tests/test_api.lua` loads the compiled module and compares it with these
files in both directions: a C function, method or constant missing here (or
described here but missing in C) fails the test, and so does a constant whose
value differs. It also fails when the generated files are out of date.

## Adding a function

1. Write it in C and register it (`src/core/lua_*.c`).
2. Describe it in `api/<module>.lua`.
3. Run `lua scripts/gen_api.lua` and `lua tests/test_api.lua`.

## Format

`PudimBasicsGl.lua` describes the module table itself and lists the modules
in order. Every other file describes one module (`pb.<name>`) and returns:

```lua
return {
    name = "window",                 -- pb.window
    summary = "One line",            -- used in the module list
    doc = [[Markdown]],              -- optional, longer description
    aliases = { ... },               -- type aliases
    classes = { ... },               -- objects (userdata) and table shapes
    constants = { ... },             -- pb.window.NAME = value
    tables = { ... },                -- sub-tables of constants (pb.renderer.colors)
    functions = { ... },
}
```

**Functions** (and methods, inside a class):

```lua
{
    name = "create",
    summary = "Short description for the README table",
    summary_pt = "A mesma, em português (README.pt-br.md)",
    doc = [[Full markdown description (hover text and docs/api.md)]],
    params = { { "width", "integer", "description" }, { "title?", "string" } },
    returns = { { "Window?", "window", "description" }, { "string?", "error" } },
    overloads = { "fun(options: table): boolean" },   -- other ways to call it
    example = [[local window = pb.window.create(800, 600, "Game")]],
}
```

A parameter is optional when its name or type ends with `?`. Methods are
written without `self`.

**Classes**:

```lua
{
    name = "Texture",                        -- annotated as PudimBasicsGl.Texture
    metatable = "PudimBasicsGl.Texture",     -- userdata: the test checks its methods
    instance = "texture",                    -- variable name used in the docs
    doc = [[...]], example = [[...]],
    fields = { { "r", "number", "description" } },
    operators = { { "mul", "Mat|number", "Mat" }, { "unm", nil, "Mat" } },  -- ---@operator
    methods = { ... },                       -- same format as functions
    methods_from = "window",                 -- module functions taking this object are methods too
}
```

**Aliases**: `{ name = "PointList", type = "number[]|number[][]", doc = "..." }`,
or with `values = { { '"alpha"', "description" }, ... }` for a list of strings.

**Constants**: `{ "KEY_SPACE", 32, "description" }`; a plain string starts a
new group (a heading in the docs). Add `type = "Color"` when the value is a
table.

Type names: write the short name of a type described here (`Texture`,
`Color`); the generated annotations qualify them (`PudimBasicsGl.Texture`) so
they never clash with classes of the user's own code.
