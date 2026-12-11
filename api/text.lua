-- pb.text: TrueType fonts. See api/README.md.
return {
    name = "text",
    summary = "Text rendering and font module",
    classes = {
        {
            name = "Font",
            metatable = "PudimBasicsGl.Font",
            instance = "font",
            doc = [[
Opaque font handle (userdata). Loaded via `pb.text.load()`.

Automatically freed by **garbage collection**, or manually via `:destroy()`.]],
            example = [[
local font = pb.text.load("fonts/NotoSans.ttf", 24)
font:draw("Hello!", 10, 10, 1.0, 1.0, 1.0, 1.0)
local w, h = font:measure("Hello!")]],
            methods = {
                {
                    name = "draw",
                    summary = "Draw UTF-8 text at position with color (Latin with accents, `€`, dashes and quotes; other characters show as `?`)",
                    summary_pt = "Desenha texto UTF-8 na posição com cor (latim com acentos, `€`, travessões e aspas; outros caracteres aparecem como `?`)",
                    doc = "Draw text at position with color",
                    params = {
                        { "text", "string" },
                        { "x", "number" },
                        { "y", "number" },
                        { "r", "number|Color" },
                        { "g?", "number" },
                        { "b?", "number" },
                        { "a?", "number" },
                    },
                },
                {
                    name = "measure",
                    summary = "Get text width and height without drawing",
                    summary_pt = "Retorna largura e altura do texto sem desenhar",
                    doc = "Measure text width and height without drawing",
                    params = {
                        { "text", "string" },
                    },
                    returns = {
                        { "number" },
                        { "number" },
                    },
                },
                {
                    name = "set_size",
                    summary = "Change font size (re-rasterizes atlas)",
                    summary_pt = "Altera tamanho da fonte (re-rasteriza atlas)",
                    doc = "Change font size (re-rasterizes the glyph atlas)",
                    params = {
                        { "size", "number" },
                    },
                },
                {
                    name = "get_size",
                    summary = "Get current font size in pixels",
                    summary_pt = "Retorna tamanho atual da fonte em pixels",
                    doc = "Get current font size in pixels",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "get_line_height",
                    summary = "Get line height in pixels",
                    summary_pt = "Retorna altura da linha em pixels",
                    doc = "Get line height in pixels",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "destroy",
                    summary = "Free font resources",
                    summary_pt = "Libera recursos da fonte",
                    doc = "Destroy font and free resources",
                },
            },
        },
    },
    functions = {
        {
            name = "load",
            summary = "Load a TrueType font (.ttf) at pixel size (default 24), returns Font",
            summary_pt = "Carrega fonte TrueType (.ttf) no tamanho em pixels (padrão 24), retorna Font",
            doc = [[
Load a **TrueType** font file (`.ttf`) at a given pixel size.

Returns `nil, error_string` on failure (does **not** throw).]],
            params = {
                { "filepath", "string", "Path to the `.ttf` font file" },
                { "size?", "number", "Font size in pixels (default: `24`)" },
            },
            returns = {
                { "Font?", "font", "The loaded font, or `nil` on failure" },
                { "string?", "error", "Error message if loading failed" },
            },
            overloads = {
                "fun(self: PudimBasicsGl.text, filepath: string, size?: number): Font?, string?",
            },
            example = "local font = pb.text.load(\"/usr/share/fonts/noto/NotoSans-Regular.ttf\", 20)",
        },
        {
            name = "flush",
            summary = "Flush pending text draws",
            summary_pt = "Faz flush de desenhos de texto pendentes",
            doc = [[
Flush pending text draws to the GPU.

Normally handled automatically by batch switching.]],
        },
    },
}
