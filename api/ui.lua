-- pb.ui: immediate-mode GUI. See api/README.md.
return {
    name = "ui",
    summary = "Immediate-mode GUI module (panels, buttons, sliders, checkboxes, text inputs, layouts)",
    classes = {
        {
            name = "UiLayoutOptions",
            exact = true,
            fields = {
                { "x?", "number" },
                { "y?", "number" },
                { "w?", "number" },
                { "direction?", "\"column\"|\"row\"", "Default `\"column\"`" },
                { "spacing?", "number", "Gap between items (default: theme spacing, or the parent's)" },
                { "item_height?", "number", "Default item height (default: theme item_height, or the parent's)" },
                { "item_width?", "number", "Fixed item width in a row" },
                { "columns?", "integer", "Split a row's width evenly between this many items" },
            },
        },
        {
            name = "UiTheme",
            exact = true,
            fields = {
                { "panel_bg?", "number[]", "Colors are `{r, g, b, a?}` (0–1)" },
                { "panel_header?", "number[]" },
                { "panel_border?", "number[]" },
                { "title_text?", "number[]" },
                { "text?", "number[]" },
                { "text_muted?", "number[]", "Placeholders" },
                { "button?", "number[]", "Default button color" },
                { "button_text?", "number[]" },
                { "border?", "number[]" },
                { "slider_bg?", "number[]" },
                { "slider_fill?", "number[]" },
                { "slider_fill_active?", "number[]" },
                { "input_bg?", "number[]" },
                { "accent?", "number[]", "Focus outline, check mark, caret" },
                { "header_height?", "number", "Panel title bar height" },
                { "padding?", "number" },
                { "spacing?", "number" },
                { "item_height?", "number", "Default widget height in layouts" },
                { "corner_radius?", "number", "`0` = square corners" },
            },
        },
    },
    functions = {
        {
            name = "set_font",
            summary = "Set the font used by UI widgets (`nil` clears)",
            summary_pt = "Fonte usada pelos widgets (`nil` limpa)",
            doc = [[
Set the font used by **all** UI widgets (labels, buttons, sliders).

Must be called **before** `begin_frame()` (or at any time to switch fonts).
The UI keeps the font alive while it uses it; `font:destroy()` also removes
it from the UI, and `nil` clears it.]],
            params = {
                { "font", "Font|nil", "The loaded font to use, or `nil`" },
            },
            example = [[
local font = pb.text.load("font.ttf", 16)
pb.ui.set_font(font)]],
        },
        {
            name = "begin_frame",
            summary = "Begin a new UI frame (reads mouse state automatically)",
            summary_pt = "Inicia um frame de UI (lê o mouse automaticamente)",
            doc = [[
Begin a new **UI frame**.

Call **once per frame** before any UI widgets. Reads the mouse state
from the active window automatically.]],
            example = [[
pb.renderer.begin_ui(W, H)
pb.ui.begin_frame()
-- ... draw UI widgets ...
pb.ui.end_frame()
pb.renderer.end_ui()]],
        },
        {
            name = "end_frame",
            summary = "End current UI frame and draw everything",
            summary_pt = "Encerra o frame de UI e desenha tudo",
            doc = [[
End the current **UI frame** and flush all pending draws.

Call **once per frame** after all UI widgets.]],
        },
        {
            name = "label",
            summary = "Draw a text label",
            summary_pt = "Texto",
            doc = [[
Draw a **text label** at the given position.

Inside a layout, `x`/`y` can be omitted (the text is centered in the slot).]],
            params = {
                { "text", "string", "The text to display" },
                { "x?", "number", "X position (omit inside a layout)" },
                { "y?", "number", "Y position" },
                { "r?", "number", "Red component (`0`–`1`, default `1`)" },
                { "g?", "number", "Green component (`0`–`1`, default `1`)" },
                { "b?", "number", "Blue component (`0`–`1`, default `1`)" },
                { "a?", "number", "Alpha component (`0`–`1`, default `1`)" },
            },
            overloads = {
                "fun(options: { text: string, x?: number, y?: number, color?: number[] })",
            },
            example = "pb.ui.label(\"Score: 1200\", 10, 10, 1.0, 1.0, 1.0, 1.0)",
        },
        {
            name = "panel",
            summary = "Draw a background panel with title",
            summary_pt = "Painel com barra de título; retorna a área de conteúdo (x, y, w, h)",
            doc = [[
Draw a **panel** (dark rectangle with optional title bar).

Returns the content area (below the title bar, inside the padding), ready
for `ui.begin_layout`.]],
            params = {
                { "title?", "string", "Title text for the header bar (`nil` for no title)" },
                { "x", "number", "X position" },
                { "y", "number", "Y position" },
                { "w", "number", "Width" },
                { "h", "number", "Height" },
            },
            returns = {
                { "number", "content_x" },
                { "number", "content_y" },
                { "number", "content_w" },
                { "number", "content_h" },
            },
            overloads = {
                "fun(options: { title?: string, x: number, y: number, w: number, h: number }): number, number, number, number",
            },
            example = "pb.ui.panel(\"Inventory\", 10, 10, 300, 400)",
        },
        {
            name = "button",
            summary = "Draw an interactive button (returns true if clicked)",
            summary_pt = "Botão (retorna `true` ao clicar ou com Enter/Espaço em foco)",
            doc = [[
Draw an interactive **button**. Returns `true` when clicked (on mouse release).

Each button needs a **unique** `id` string so the UI system can track
hover and active state across frames.

Also activated by Enter/Space while it has keyboard focus.]],
            params = {
                { "id", "string", "Unique identifier for this button" },
                { "label", "string", "Text displayed on the button" },
                { "x?", "number", "X position (omit inside a layout)" },
                { "y?", "number", "Y position" },
                { "w?", "number", "Width (default 120, or the layout's)" },
                { "h?", "number", "Height (default: theme item_height)" },
                { "r?", "number", "Background red component (`0`–`1`, default: theme `button`)" },
                { "g?", "number", "Background green component" },
                { "b?", "number", "Background blue component" },
            },
            returns = {
                { "boolean", "clicked", "`true` if the button was clicked this frame" },
            },
            overloads = {
                "fun(options: { id: string, label?: string, x?: number, y?: number, w?: number, h?: number, color?: number[] }): boolean",
            },
            example = [[
if pb.ui.button("btn_play", "Play", 100, 200, 120, 40) then
    start_game()
end]],
        },
        {
            name = "slider",
            summary = "Draw an interactive slider (returns updated value)",
            summary_pt = "Slider (retorna o valor; setas mexem quando em foco)",
            doc = [[
Draw an interactive **slider** for adjusting a numeric value.

Drag horizontally to change the value between `min` and `max`.
Each slider needs a **unique** `id` string.

Left/Right arrows move it while it has keyboard focus.]],
            params = {
                { "id", "string", "Unique identifier for this slider" },
                { "label", "string", "Label text displayed on the slider" },
                { "x", "number|nil", "X position (`nil` inside a layout)" },
                { "y", "number|nil", "Y position" },
                { "w", "number|nil", "Width" },
                { "h", "number|nil", "Height" },
                { "value", "number", "Current value" },
                { "min", "number", "Minimum value" },
                { "max", "number", "Maximum value" },
            },
            returns = {
                { "number", "value", "The (possibly updated) value" },
            },
            overloads = {
                "fun(options: { id: string, label?: string, value: number, min?: number, max?: number, step?: number, x?: number, y?: number, w?: number, h?: number }): number",
            },
            example = "volume = pb.ui.slider(\"vol\", \"Volume\", 10, 100, 200, 20, volume, 0.0, 1.0)",
        },
        {
            name = "checkbox",
            summary = "Checkbox (returns the new state)",
            summary_pt = "Checkbox (retorna o novo estado)",
            doc = [[
Draw a **checkbox** with a label on its right. Click it (or focus it and
press Enter/Space) to toggle.]],
            params = {
                { "id", "string" },
                { "label", "string" },
                { "checked", "boolean" },
                { "x?", "number" },
                { "y?", "number" },
                { "size?", "number", "Box size (default 20)" },
            },
            returns = {
                { "boolean", "checked", "The new state" },
            },
            overloads = {
                "fun(options: { id: string, label?: string, checked: boolean, x?: number, y?: number, w?: number, h?: number }): boolean",
            },
            example = [[
sound_on = pb.ui.checkbox("sound", "Sound", sound_on, 20, 80)
sound_on = pb.ui.checkbox{ id = "sound", label = "Sound", checked = sound_on }  -- in a layout]],
        },
        {
            name = "text_input",
            summary = "Text field (returns text, changed, submitted)",
            summary_pt = "Campo de texto (retorna texto, mudou, enviado)",
            doc = [[
Single-line **text input** (UTF-8). Click it or Tab to it to type;
Backspace deletes, Ctrl+V pastes, Enter submits, Esc / clicking elsewhere
leaves it.]],
            params = {
                { "id", "string" },
                { "text", "string", "Current text" },
                { "x?", "number" },
                { "y?", "number" },
                { "w?", "number" },
                { "h?", "number" },
            },
            returns = {
                { "string", "text", "The (possibly edited) text" },
                { "boolean", "changed", "The text changed this frame" },
                { "boolean", "submitted", "Enter was pressed this frame" },
            },
            overloads = {
                "fun(options: { id: string, text: string, placeholder?: string, max_length?: integer, x?: number, y?: number, w?: number, h?: number }): string, boolean, boolean",
            },
            example = [[
local submitted
name, _, submitted = pb.ui.text_input{ id = "name", text = name, placeholder = "Your name" }
if submitted then save(name) end]],
        },
        {
            name = "begin_layout",
            summary = "Automatic column/row layout; widgets without coordinates take the next slot",
            summary_pt = "Layout automático em coluna/linha; widgets sem coordenadas ocupam o próximo espaço",
            doc = [[
Start an automatic layout. Widgets without coordinates take its next slot.
Without x/y the layout fills the next slot of the enclosing layout (nesting).]],
            params = {
                { "x?", "number" },
                { "y?", "number" },
                { "w?", "number" },
                { "options?", "UiLayoutOptions" },
            },
            overloads = {
                "fun(options: UiLayoutOptions)",
            },
            example = [[
local cx, cy, cw = pb.ui.panel("Settings", 20, 20, 260, 220)
pb.ui.begin_layout(cx, cy, cw)
volume = pb.ui.slider{ id = "vol", label = "Volume", value = volume }
muted = pb.ui.checkbox{ id = "mute", label = "Mute", checked = muted }
pb.ui.begin_layout(nil, nil, nil, { direction = "row", columns = 2 })
if pb.ui.button("ok", "OK") then apply() end
if pb.ui.button("cancel", "Cancel") then close() end
pb.ui.end_layout()
pb.ui.end_layout()]],
        },
        {
            name = "end_layout",
            summary = "End the innermost layout (returns the size used)",
            summary_pt = "Encerra o layout mais interno (retorna o tamanho usado)",
            doc = "End the innermost layout.",
            returns = {
                { "number", "used_width" },
                { "number", "used_height" },
            },
        },
        {
            name = "layout_next",
            summary = "Reserve the next slot (for custom drawing)",
            summary_pt = "Reserva o próximo espaço (para desenho próprio)",
            doc = "Reserve the next slot of the current layout (for custom drawing).",
            params = {
                { "w?", "number", "Requested width (default: the layout's)" },
                { "h?", "number", "Requested height (default: the layout's item height)" },
            },
            returns = {
                { "number", "x" },
                { "number", "y" },
                { "number", "w" },
                { "number", "h" },
            },
        },
        {
            name = "spacer",
            summary = "Empty space in the layout",
            summary_pt = "Espaço vazio no layout",
            doc = "Empty space in the current layout.",
            params = {
                { "size?", "number", "Default: theme spacing" },
            },
        },
        {
            name = "get_focus",
            summary = "Id of the widget with keyboard focus (Tab, Shift+Tab, Enter/Space, arrows, Esc)",
            summary_pt = "Id do widget com o foco do teclado (Tab, Shift+Tab, Enter/Espaço, setas, Esc)",
            doc = "Id of the widget with keyboard focus, or `nil`.",
            returns = {
                { "string?" },
            },
        },
        {
            name = "set_focus",
            summary = "Give keyboard focus to a widget (`nil` clears)",
            summary_pt = "Dá o foco do teclado a um widget (`nil` limpa)",
            doc = "Give keyboard focus to a widget (`nil` clears). Tab / Shift+Tab also move it.",
            params = {
                { "id", "string|nil" },
            },
        },
        {
            name = "wants_keyboard",
            summary = "`true` while a text input has focus (skip game shortcuts)",
            summary_pt = "`true` enquanto um campo de texto tem foco (ignore atalhos do jogo)",
            doc = "`true` while a text input has focus: skip game shortcuts (WASD...) then.",
            returns = {
                { "boolean" },
            },
        },
        {
            name = "set_theme",
            summary = "Change colors, spacing and `corner_radius`",
            summary_pt = "Altera cores, espaçamentos e `corner_radius`",
            doc = [[
Change the UI look. Only the given keys change; `nil` restores the default.
Unknown keys raise an error.]],
            params = {
                { "theme", "UiTheme|nil" },
            },
            example = "pb.ui.set_theme{ button = { 0.8, 0.3, 0.4 }, accent = { 1, 0.8, 0.2 }, corner_radius = 6 }",
        },
        {
            name = "get_theme",
            summary = "Copy of the current theme",
            summary_pt = "Cópia do tema atual",
            doc = "A copy of the current theme (every key filled in).",
            returns = {
                { "UiTheme" },
            },
        },
    },
}
