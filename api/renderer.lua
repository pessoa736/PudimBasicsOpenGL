-- pb.renderer: clearing, primitives, blending, render targets. See api/README.md.
return {
    name = "renderer",
    summary = "2D rendering module",
    aliases = {
        {
            name = "PointList",
            doc = "A list of points: flat `{x1, y1, x2, y2, ...}` or nested `{{x, y}, ...}`.",
            type = "number[]|number[][]",
        },
        {
            name = "BlendMode",
            values = {
                { "\"alpha\"", "normal transparency (default)" },
                { "\"add\"", "additive: glow, light, particles" },
                { "\"multiply\"", "darken: shadows, tinting" },
                { "\"premultiplied\"", "colors already multiplied by alpha (e.g. render targets drawn again)" },
                { "\"none\"", "overwrite, alpha ignored" },
            },
        },
    },
    classes = {
        {
            name = "Color",
            doc = [[
A color with components from `0` to `1`, as made by `pb.renderer.color`.
Drawing functions take either one `Color` table or the `r, g, b, a?` numbers.]],
            fields = {
                { "r", "number", "Red component (0.0 - 1.0)" },
                { "g", "number", "Green component (0.0 - 1.0)" },
                { "b", "number", "Blue component (0.0 - 1.0)" },
                { "a", "number?", "Alpha component (0.0 - 1.0), defaults to 1.0" },
            },
        },
        {
            name = "RendererInfo",
            doc = "OpenGL driver information returned by `pb.renderer.get_info` (empty without a window).",
            fields = {
                { "version", "string", "OpenGL version, e.g. `\"4.6 (Core Profile) Mesa 26.0.1\"`" },
                { "renderer", "string", "GPU name, e.g. `\"AMD Radeon RX 6600\"`" },
                { "vendor", "string", "Driver vendor" },
                { "glsl_version", "string", "Shading language version" },
            },
        },
    },
    tables = {
        {
            name = "colors",
            doc = "Predefined colors (`Color` tables). Read-only by convention: copy before changing one.",
            constants = {
                { "WHITE", { r = 1.0, g = 1.0, b = 1.0, a = 1.0 }, type = "Color" },
                { "BLACK", { r = 0.0, g = 0.0, b = 0.0, a = 1.0 }, type = "Color" },
                { "RED", { r = 1.0, g = 0.0, b = 0.0, a = 1.0 }, type = "Color" },
                { "GREEN", { r = 0.0, g = 1.0, b = 0.0, a = 1.0 }, type = "Color" },
                { "BLUE", { r = 0.0, g = 0.0, b = 1.0, a = 1.0 }, type = "Color" },
                { "YELLOW", { r = 1.0, g = 1.0, b = 0.0, a = 1.0 }, type = "Color" },
                { "CYAN", { r = 0.0, g = 1.0, b = 1.0, a = 1.0 }, type = "Color" },
                { "MAGENTA", { r = 1.0, g = 0.0, b = 1.0, a = 1.0 }, type = "Color" },
                { "ORANGE", { r = 1.0, g = 0.5, b = 0.0, a = 1.0 }, type = "Color" },
                { "PURPLE", { r = 0.5, g = 0.0, b = 0.5, a = 1.0 }, type = "Color" },
                { "GRAY", { r = 0.5, g = 0.5, b = 0.5, a = 1.0 }, type = "Color" },
                { "DARK_GRAY", { r = 0.25, g = 0.25, b = 0.25, a = 1.0 }, type = "Color" },
                { "LIGHT_GRAY", { r = 0.75, g = 0.75, b = 0.75, a = 1.0 }, type = "Color" },
            },
        },
    },
    functions = {
        {
            name = "init",
            summary = "Create the renderer's GPU objects; returns `true` or `nil, err` (optional, done lazily)",
            summary_pt = "Cria os objetos de GPU do renderer; retorna `true` ou `nil, erro` (opcional, também é feito sob demanda)",
            doc = [[
Initialize the **OpenGL renderer** for the current window.

Creates the built-in shaders and buffers. Optional: they are also created
on first use, but calling it right after `window.create` reports driver /
shader problems early instead of drawing nothing.]],
            returns = {
                { "boolean?", "ok", "`true` on success, `nil` on failure" },
                { "string?", "error", "Error message (e.g. shader compile log) on failure" },
            },
            example = [[
local window = pb.window.create(800, 600, "Game")
assert(pb.renderer.init())]],
        },
        {
            name = "clear",
            summary = "Clear screen with color",
            summary_pt = "Limpa a tela com a cor",
            doc = [[
Clear the screen with a solid color.

Call at the **beginning** of each frame before drawing.]],
            params = {
                { "r", "number", "Red component (`0.0` – `1.0`)" },
                { "g", "number", "Green component (`0.0` – `1.0`)" },
                { "b", "number", "Blue component (`0.0` – `1.0`)" },
                { "a", "number?", "Alpha component (`0.0` – `1.0`), defaults to `1.0`" },
            },
            example = "pb.renderer.clear(0.1, 0.1, 0.15, 1.0)  -- dark blue-gray",
        },
        {
            name = "begin",
            summary = "Begin 2D rendering batch",
            summary_pt = "Inicia um batch de render 2D",
            doc = [[
Begin a **2D rendering batch** with camera-aware projection.

Sets up the projection matrix using the current camera state.
All draw calls between `begin()` and `finish()` are batched
for efficient rendering.]],
            params = {
                { "width", "integer", "Screen/viewport width" },
                { "height", "integer", "Screen/viewport height" },
            },
            example = [[
local w, h = pb.window.get_size(window)
pb.renderer.begin(w, h)
-- draw stuff...
pb.renderer.finish()]],
        },
        {
            name = "finish",
            summary = "End rendering batch",
            summary_pt = "Finaliza o batch de render",
            doc = [[
End the 2D rendering batch and **flush** all pending geometry to the GPU.

Pair with `pb.renderer.begin()`.]],
        },
        {
            name = "flush",
            summary = "Flush without ending batch",
            summary_pt = "Faz flush sem terminar o batch",
            doc = [[
Flush the current primitive batch **without** ending the render pass.

Useful when you need to force draw order between different batch types
(primitives → textures → text). With auto-flush batch switching this is
rarely needed.]],
        },
        {
            name = "pixel",
            summary = "Draw a point",
            summary_pt = "Desenha um ponto",
            doc = [[
Draw a single **pixel** (point).

Size can be changed with `set_point_size()`.]],
            params = {
                { "x", "number", "X coordinate" },
                { "y", "number", "Y coordinate" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
        },
        {
            name = "line",
            summary = "Draw a line",
            summary_pt = "Desenha uma linha",
            doc = [[
Draw a **line** between two points.

Width can be changed with `set_line_width()`.]],
            params = {
                { "x1", "number", "Start X coordinate" },
                { "y1", "number", "Start Y coordinate" },
                { "x2", "number", "End X coordinate" },
                { "y2", "number", "End Y coordinate" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
            example = "pb.renderer.line(0, 0, 100, 100, 1.0, 0.0, 0.0, 1.0)  -- red diagonal",
        },
        {
            name = "rect",
            summary = "Draw rectangle outline",
            summary_pt = "Desenha contorno de retângulo",
            doc = "Draw a **rectangle outline** (wireframe).",
            params = {
                { "x", "number", "X coordinate (top-left)" },
                { "y", "number", "Y coordinate (top-left)" },
                { "width", "number", "Rectangle width" },
                { "height", "number", "Rectangle height" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
            example = "pb.renderer.rect(10, 10, 200, 100, 0.0, 1.0, 0.0, 1.0)  -- green outline",
        },
        {
            name = "rect_filled",
            summary = "Draw filled rectangle",
            summary_pt = "Desenha retângulo preenchido",
            doc = "Draw a **filled rectangle**.",
            params = {
                { "x", "number", "X coordinate (top-left)" },
                { "y", "number", "Y coordinate (top-left)" },
                { "width", "number", "Rectangle width" },
                { "height", "number", "Rectangle height" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
            example = "pb.renderer.rect_filled(50, 50, 120, 80, 0.2, 0.5, 0.9, 1.0)",
        },
        {
            name = "circle",
            summary = "Draw circle outline",
            summary_pt = "Desenha contorno de círculo",
            doc = "Draw a **circle outline**.",
            params = {
                { "cx", "number", "Center X coordinate" },
                { "cy", "number", "Center Y coordinate" },
                { "radius", "number", "Circle radius in pixels" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
        },
        {
            name = "circle_filled",
            summary = "Draw filled circle",
            summary_pt = "Desenha círculo preenchido",
            doc = "Draw a **filled circle**.",
            params = {
                { "cx", "number", "Center X coordinate" },
                { "cy", "number", "Center Y coordinate" },
                { "radius", "number", "Circle radius in pixels" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
            example = "pb.renderer.circle_filled(200, 200, 50, 1.0, 0.5, 0.0, 1.0)  -- orange",
        },
        {
            name = "triangle",
            summary = "Draw triangle outline",
            summary_pt = "Desenha contorno de triângulo",
            doc = "Draw a **triangle outline**.",
            params = {
                { "x1", "number", "First vertex X" },
                { "y1", "number", "First vertex Y" },
                { "x2", "number", "Second vertex X" },
                { "y2", "number", "Second vertex Y" },
                { "x3", "number", "Third vertex X" },
                { "y3", "number", "Third vertex Y" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
        },
        {
            name = "triangle_filled",
            summary = "Draw filled triangle",
            summary_pt = "Desenha triângulo preenchido",
            doc = "Draw a **filled triangle**.",
            params = {
                { "x1", "number", "First vertex X" },
                { "y1", "number", "First vertex Y" },
                { "x2", "number", "Second vertex X" },
                { "y2", "number", "Second vertex Y" },
                { "x3", "number", "Third vertex X" },
                { "y3", "number", "Third vertex Y" },
                { "r", "number|Color", "Red component or `Color` table" },
                { "g", "number?", "Green component (if `r` is number)" },
                { "b", "number?", "Blue component (if `r` is number)" },
                { "a", "number?", "Alpha component (if `r` is number)" },
            },
            example = "pb.renderer.triangle_filled(100, 10, 50, 90, 150, 90, 0.0, 0.8, 0.3, 1.0)",
        },
        {
            name = "set_point_size",
            summary = "Set the point size of `pixel`",
            summary_pt = "Define o tamanho dos pontos de `pixel`",
            doc = "Set the **point size** for `pixel()` drawing.",
            params = {
                { "size", "number", "Point size in pixels (default `1.0`, minimum `1.0`)" },
            },
        },
        {
            name = "get_point_size",
            summary = "Current point size",
            summary_pt = "Tamanho atual dos pontos",
            doc = "Get the current point size.",
            returns = {
                { "number", "size", "Point size in pixels" },
            },
        },
        {
            name = "set_line_width",
            summary = "Set the width of lines and outlines (any width, drawn as triangles)",
            summary_pt = "Define a largura de linhas e contornos (qualquer largura, desenhada com triângulos)",
            doc = [[
Set the **line width** for `line()` and outline drawing
(`rect`, `circle`, `triangle`).

Widths above `1` are drawn as triangles, so they work on every driver
(the OpenGL core profile has no wide lines). Lines use butt caps; `rect`
and `circle` outlines are centered on the shape's edge.]],
            params = {
                { "width", "number", "Line width in pixels (default `1.0`, minimum `1.0`)" },
            },
        },
        {
            name = "get_line_width",
            summary = "Current line width",
            summary_pt = "Largura atual das linhas",
            doc = "Get the current line width.",
            returns = {
                { "number", "width", "Line width in pixels" },
            },
        },
        {
            name = "polyline",
            summary = "Open line through `{x1, y1, x2, y2, ...}` (or `{{x, y}, ...}`)",
            summary_pt = "Linha aberta por `{x1, y1, x2, y2, ...}` (ou `{{x, y}, ...}`)",
            doc = "Draw an open line through the points (uses `set_line_width`).",
            params = {
                { "points", "PointList", "At least 2 points" },
                { "r", "number|Color", "Red (`0`–`1`) or a color table" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
        },
        {
            name = "polygon",
            summary = "Polygon outline",
            summary_pt = "Contorno de polígono",
            doc = "Draw the outline of a closed polygon.",
            params = {
                { "points", "PointList", "At least 2 points" },
                { "r", "number|Color" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
        },
        {
            name = "polygon_filled",
            summary = "Filled polygon (concave shapes work)",
            summary_pt = "Polígono preenchido (côncavos funcionam)",
            doc = "Fill a simple polygon, convex **or concave** (no self-intersections).",
            params = {
                { "points", "PointList", "At least 3 points" },
                { "r", "number|Color" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
            example = "pb.renderer.polygon_filled({ 0,0, 100,0, 100,40, 40,40, 40,100, 0,100 }, 1, 0.5, 0)  -- an \"L\"",
        },
        {
            name = "arc",
            summary = "Arc (0° = right, clockwise)",
            summary_pt = "Arco (0° = direita, sentido horário)",
            doc = [[
Draw an arc. Angles in **degrees**: `0` points right (+x) and angles grow
clockwise on screen (y points down), so `0 → 90` is the bottom-right quarter.]],
            params = {
                { "cx", "number" },
                { "cy", "number" },
                { "radius", "number" },
                { "start_deg", "number" },
                { "end_deg", "number" },
                { "r", "number|Color" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
        },
        {
            name = "arc_filled",
            summary = "Pie slice (0° = right, clockwise)",
            summary_pt = "Fatia preenchida (0° = direita, sentido horário)",
            doc = "Fill a pie slice (same angle convention as `arc`).",
            params = {
                { "cx", "number" },
                { "cy", "number" },
                { "radius", "number" },
                { "start_deg", "number" },
                { "end_deg", "number" },
                { "r", "number|Color" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
        },
        {
            name = "rect_rounded",
            summary = "Rounded rectangle outline",
            summary_pt = "Contorno de retângulo arredondado",
            doc = "Draw a rounded rectangle outline. `radius` is clamped to half the smaller side.",
            params = {
                { "x", "number" },
                { "y", "number" },
                { "w", "number" },
                { "h", "number" },
                { "radius", "number" },
                { "r", "number|Color" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
        },
        {
            name = "rect_rounded_filled",
            summary = "Filled rounded rectangle",
            summary_pt = "Retângulo arredondado preenchido",
            doc = "Fill a rounded rectangle.",
            params = {
                { "x", "number" },
                { "y", "number" },
                { "w", "number" },
                { "h", "number" },
                { "radius", "number" },
                { "r", "number|Color" },
                { "g?", "number" },
                { "b?", "number" },
                { "a?", "number" },
            },
        },
        {
            name = "set_blend_mode",
            summary = "`\"alpha\"` (default), `\"add\"`, `\"multiply\"`, `\"premultiplied\"` or `\"none\"`",
            summary_pt = "`\"alpha\"` (padrão), `\"add\"`, `\"multiply\"`, `\"premultiplied\"` ou `\"none\"`",
            doc = [[
Set how new pixels combine with what is already drawn (pending draws are
flushed first). Applies to primitives, textures and text.]],
            params = {
                { "mode", "BlendMode" },
            },
        },
        {
            name = "get_blend_mode",
            summary = "Current blend mode",
            summary_pt = "Modo de blend atual",
            returns = {
                { "BlendMode", "mode" },
            },
        },
        {
            name = "set_target",
            summary = "Draw into a render target texture, `nil` = back to the window",
            summary_pt = "Desenha numa textura (render target); `nil` volta para a janela",
            doc = [[
Draw into a texture made with `pb.texture.create_target` instead of the
window; `nil` goes back to the window.

Pending draws are flushed; viewport and projection follow the target size
(the camera still applies; use `begin_ui` for plain pixels). `read_pixel`
reads the target while it is bound. `renderer.finish()` also returns to the
window.]],
            params = {
                { "texture", "Texture|nil" },
            },
            returns = {
                { "true|nil", "ok" },
                { "string?", "error" },
            },
            example = [[
local canvas = pb.texture.create_target(320, 180)
-- each frame:
pb.renderer.begin(w, h)
pb.renderer.set_target(canvas)
pb.renderer.clear(0, 0, 0, 0)
draw_world()
pb.renderer.set_target(nil)
canvas:draw(0, 0, w, h)       -- scaled up (use canvas:set_filter("nearest") for pixel art)
pb.renderer.finish()]],
        },
        {
            name = "get_target",
            summary = "Texture being drawn into, or `nil` for the window",
            summary_pt = "Textura em que se desenha, ou `nil` para a janela",
            doc = "The texture currently drawn into, or `nil` for the window.",
            returns = {
                { "Texture|nil" },
            },
        },
        {
            name = "color",
            summary = "Create a color table (0.0-1.0 floats or hex)",
            summary_pt = "Cria uma tabela de cor (floats 0.0-1.0 ou hex)",
            doc = "Create a `Color` table from float components.",
            params = {
                { "r", "number|integer", "Red (`0.0`–`1.0`) or hex integer (`0xRRGGBB`)" },
                { "g", "number?", "Green (`0.0`–`1.0`)" },
                { "b", "number?", "Blue (`0.0`–`1.0`)" },
                { "a", "number?", "Alpha (`0.0`–`1.0`), defaults to `1.0`" },
            },
            returns = {
                { "Color", "color", "The color table" },
            },
            example = [[
local red = pb.renderer.color(1.0, 0.0, 0.0)
local hex = pb.renderer.color(0xFF6600)  -- from hex]],
        },
        {
            name = "color255",
            summary = "Create a color table from 0-255 integers",
            summary_pt = "Cria uma tabela de cor a partir de inteiros 0-255",
            doc = "Create a `Color` table from **integer** values `0`–`255`.",
            params = {
                { "r", "integer", "Red component (`0`–`255`)" },
                { "g", "integer", "Green component (`0`–`255`)" },
                { "b", "integer", "Blue component (`0`–`255`)" },
                { "a", "integer?", "Alpha component (`0`–`255`), defaults to `255`" },
            },
            returns = {
                { "Color", "color", "The color table (internally converted to `0.0`–`1.0`)" },
            },
            example = "local coral = pb.renderer.color255(255, 127, 80)",
        },
        {
            name = "color_unpack",
            summary = "Unpack Color table → r, g, b, a (0.0-1.0)",
            summary_pt = "Desempacota Color → r, g, b, a (0.0-1.0)",
            doc = "Unpack a `Color` table into four float values.",
            params = {
                { "color", "Color", "The color table to unpack" },
            },
            returns = {
                { "number", "r", "Red (`0.0`–`1.0`)" },
                { "number", "g", "Green (`0.0`–`1.0`)" },
                { "number", "b", "Blue (`0.0`–`1.0`)" },
                { "number", "a", "Alpha (`0.0`–`1.0`)" },
            },
            example = "local r, g, b, a = pb.renderer.color_unpack(pb.renderer.colors.RED)",
        },
        {
            name = "set_clear_color",
            summary = "Set OpenGL clear color state",
            summary_pt = "Define o estado da cor de limpeza do OpenGL",
            doc = "Set the default clear color used by `clear()`.",
            params = {
                { "r", "number", "Red (`0.0`–`1.0`)" },
                { "g", "number", "Green (`0.0`–`1.0`)" },
                { "b", "number", "Blue (`0.0`–`1.0`)" },
                { "a", "number?", "Alpha (`0.0`–`1.0`), defaults to `1.0`" },
            },
        },
        {
            name = "enable_depth_test",
            summary = "Enable/disable OpenGL depth testing",
            summary_pt = "Habilita/desabilita depth test do OpenGL",
            doc = [[
Enable or disable **depth testing**.

> **Note:** Depth testing is disabled by default in this 2D engine.]],
            params = {
                { "enable", "boolean", "`true` to enable, `false` to disable" },
            },
        },
        {
            name = "enable_blend",
            summary = "Shortcut for `set_blend_mode(\"alpha\")` / `set_blend_mode(\"none\")`",
            summary_pt = "Atalho para `set_blend_mode(\"alpha\")` / `set_blend_mode(\"none\")`",
            doc = [[
Enable or disable **alpha blending**.

Blending is enabled by default with `SRC_ALPHA, ONE_MINUS_SRC_ALPHA`.
Same as `set_blend_mode(enable and "alpha" or "none")`.]],
            params = {
                { "enable", "boolean", "`true` to enable, `false` to disable" },
            },
        },
        {
            name = "set_viewport",
            summary = "Set the OpenGL viewport",
            summary_pt = "Define o viewport do OpenGL",
            doc = "Set the OpenGL **viewport** rectangle.",
            params = {
                { "x", "integer", "Viewport X offset" },
                { "y", "integer", "Viewport Y offset" },
                { "width", "integer", "Viewport width" },
                { "height", "integer", "Viewport height" },
            },
        },
        {
            name = "get_info",
            summary = "Get OpenGL info table (`version`, `renderer`, `vendor`, `glsl_version`)",
            summary_pt = "Retorna tabela com info OpenGL (`version`, `renderer`, `vendor`, `glsl_version`)",
            doc = "Get **OpenGL** driver information.",
            returns = {
                { "RendererInfo", "info", "`version`, `renderer`, `vendor` and `glsl_version`" },
            },
            example = [[
local info = pb.renderer.get_info()
print(info.version)   -- e.g. "4.6 (Core Profile) Mesa 26.0.1"
print(info.renderer)  -- e.g. "AMD Radeon RX 6600"]],
        },
        {
            name = "begin_ui",
            summary = "Begin screen-space rendering that ignores the camera",
            summary_pt = "Inicia o modo UI (espaço de tela, ignora a câmera)",
            doc = [[
Start **UI rendering mode** (screen-space, ignores camera).

Everything drawn between `begin_ui()` and `end_ui()` stays fixed on screen,
unaffected by camera position, zoom or rotation.
Useful for **HUD**, health bars, score display, menus, etc.]],
            params = {
                { "width", "integer", "Screen width in pixels" },
                { "height", "integer", "Screen height in pixels" },
            },
            example = [[
pb.renderer.begin_ui(W, H)
-- draw HUD elements here (fixed on screen)
pb.renderer.end_ui()]],
        },
        {
            name = "end_ui",
            summary = "End UI mode rendering",
            summary_pt = "Encerra o modo UI",
            doc = "End **UI rendering mode** and restore camera-based projection.",
        },
        {
            name = "rect_gradient",
            summary = "Draw a vertical color gradient rectangle",
            summary_pt = "Retângulo com gradiente vertical",
            doc = "Draw a filled rectangle with a **vertical gradient** (top → bottom).",
            params = {
                { "x", "number", "X position" },
                { "y", "number", "Y position" },
                { "width", "number", "Rectangle width" },
                { "height", "number", "Rectangle height" },
                { "top_r", "number|Color", "Top color red (`0.0`–`1.0`) or a `Color` table" },
                { "top_g?", "number", "Top color green" },
                { "top_b?", "number", "Top color blue" },
                { "top_a?", "number", "Top color alpha" },
                { "bot_r?", "number|Color", "Bottom color red (`0.0`–`1.0`) or a `Color` table" },
                { "bot_g?", "number", "Bottom color green" },
                { "bot_b?", "number", "Bottom color blue" },
                { "bot_a?", "number", "Bottom color alpha" },
            },
            overloads = {
                "fun(x: number, y: number, width: number, height: number, top_color: Color, bottom_color: Color)",
            },
            example = [[
pb.renderer.rect_gradient(0, 0, 800, 600,
    0.1, 0.1, 0.3, 1.0,   -- top: dark blue
    0.0, 0.0, 0.0, 1.0)   -- bottom: black]],
        },
        {
            name = "read_pixel",
            summary = "Read a pixel from the framebuffer (returns r, g, b, a)",
            summary_pt = "Lê um pixel do framebuffer (retorna r, g, b, a)",
            doc = [[
Read a pixel's color from the **framebuffer** (GPU readback).

Useful for automated testing or color picking. Coordinates use
**top-left** origin (the Y-flip is handled internally) and are
**framebuffer pixels** (see `window.get_framebuffer_size`). Pending
batches are flushed first, so everything drawn so far is visible.]],
            params = {
                { "x", "integer", "X coordinate (screen-space)" },
                { "y", "integer", "Y coordinate (screen-space, top-left origin)" },
                { "screen_height", "integer", "Height of the screen (needed for OpenGL Y-flip)" },
            },
            returns = {
                { "integer", "r", "Red (`0`–`255`)" },
                { "integer", "g", "Green (`0`–`255`)" },
                { "integer", "b", "Blue (`0`–`255`)" },
                { "integer", "a", "Alpha (`0`–`255`)" },
            },
            example = "local r, g, b, a = pb.renderer.read_pixel(100, 50, screen_height)",
        },
    },
}
