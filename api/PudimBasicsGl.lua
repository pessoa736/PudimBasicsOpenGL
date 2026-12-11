-- The module table itself: require("PudimBasicsGl"). See api/README.md.
return {
    name = "",
    -- Order of the modules in the generated files
    modules = {
        "window", "renderer", "texture", "time", "input", "audio", "text",
        "camera", "shader", "math", "studio", "ui",
    },
    -- Short type names of 1.2 and older, still accepted in annotations
    legacy_aliases = {
        "Window", "Color", "PointList", "BlendMode", "Texture", "Sound", "SoundGroup",
        "AudioLoadOptions", "Font", "Shader", "Vec2", "Vec3", "Vec4", "Vec", "Watcher",
        "UiLayoutOptions", "UiTheme",
    },
    doc = [[
PudimBasicsGl: a small 2D graphics library for Lua on OpenGL.

```lua
local pb = require("PudimBasicsGl")
```]],
    fields = {
        { "VERSION", "string", "Library version, `\"MAJOR.MINOR.PATCH\"`" },
    },
    aliases = {
        {
            name = "LogLevel",
            doc = "How much the library logs (see `pb.set_log_level`).",
            values = {
                { '"none"', "nothing" },
                { '"error"', "errors only" },
                { '"warn"', "errors and warnings (default)" },
                { '"info"', "also the OpenGL version and loaded assets" },
                { '"debug"', "everything" },
            },
        },
    },
    classes = {
        {
            name = "RunConfig",
            exact = true,
            doc = [[
Settings and callbacks of `pb.run`. Every field is optional; unknown fields
raise an error (a typo such as `updat` would otherwise be ignored).]],
            fields = {
                { "title?", "string", "Window title (default `\"PudimBasicsGl\"`)" },
                { "width?", "integer", "Window width (default `800`)" },
                { "height?", "integer", "Window height (default `600`)" },
                { "resizable?", "boolean", "Let the user resize the window (default `true`)" },
                { "vsync?", "boolean", "Cap the frame rate to the monitor (default `true`)" },
                { "fullscreen?", "boolean", "Start in fullscreen (default `false`)" },
                { "clear_color?", "number[]|Color|false", "Background `{r, g, b, a?}` cleared every frame (default dark gray); `false` skips the clear" },
                { "fixed_dt?", "number", "Call `update` with this fixed step (seconds), as many times as needed per frame" },
                { "max_dt?", "number", "Longest frame time passed on, so a pause (debugger, dragging the window) does not make the game jump (default `0.25`)" },
                { "load?", "fun(window: Window)", "Called once, after the window and the renderer exist" },
                { "update?", "fun(dt: number)", "Called every frame (or every `fixed_dt`) with the elapsed seconds" },
                { "draw?", "fun(width: integer, height: integer)", "Called every frame between `renderer.begin` and `renderer.finish`; the size is in framebuffer pixels" },
                { "draw_ui?", "fun(width: integer, height: integer)", "Called after `draw` in screen space (`renderer.begin_ui`), for HUDs and `pb.ui` widgets" },
                { "resize?", "fun(width: integer, height: integer)", "The framebuffer was resized" },
                { "focus?", "fun(focused: boolean)", "The window gained or lost focus" },
                { "quit?", "fun()", "The window is closing (after the last frame, before it is destroyed)" },
            },
        },
    },
    functions = {
        {
            name = "set_log_level",
            summary = "Set how much is logged (to stderr)",
            summary_pt = "Define o quanto é registrado (no stderr)",
            doc = [[
Set how much the library logs (always to **stderr**, never stdout).

Default is `"warn"`. `"info"` also shows the OpenGL version and loaded
assets. The `PB_LOG_LEVEL` environment variable sets the initial level.]],
            params = {
                { "level", "PudimBasicsGl.LogLevel" },
            },
            example = [[pb.set_log_level("info")]],
        },
        {
            name = "get_log_level",
            summary = "Current log level",
            summary_pt = "Nível de log atual",
            doc = "Get the current log level.",
            returns = {
                { "PudimBasicsGl.LogLevel", "level" },
            },
        },
        {
            name = "run",
            summary = "Optional main loop: opens the window and calls `load`, `update`, `draw`",
            summary_pt = "Loop principal opcional: abre a janela e chama `load`, `update`, `draw`",
            doc = [[
Run a game with a ready-made main loop.

Creates the window, initializes the renderer and calls your functions until
the window closes; then it destroys the window and returns. Each frame it
updates the time, polls events, calls `update(dt)`, clears the screen and
calls `draw(width, height)` and `draw_ui(width, height)`.

It is a thin layer written in Lua on top of the regular API: everything
else (`pb.window`, `pb.renderer`, ...) works as usual inside the callbacks,
and you can keep writing the loop yourself instead. To quit from code, call
`pb.window.close(window)` with the window given to `load`.

Errors raised by a callback close the window and propagate from `pb.run`
with a traceback.]],
            params = {
                { "config", "RunConfig", "Window settings and callbacks" },
            },
            example = [[
local x = 100

pb.run {
    title = "My game",
    update = function(dt)
        if pb.input.is_key_pressed(pb.input.KEY_RIGHT) then x = x + 200 * dt end
    end,
    draw = function(w, h)
        pb.renderer.rect_filled(x, h / 2 - 16, 32, 32, 1, 0.8, 0.2)
    end,
}]],
        },
    },
}
