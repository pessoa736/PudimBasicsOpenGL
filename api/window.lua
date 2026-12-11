-- pb.window: windows and their OpenGL context. See api/README.md.
return {
    name = "window",
    summary = "Window management module",
    classes = {
        {
            name = "Window",
            metatable = "PudimBasicsGl.Window",
            instance = "window",
            methods_from = "window",
            doc = [[
A window with its OpenGL context (userdata), made with `pb.window.create`.

Every `pb.window` function that takes a window also works as a method:
`window:swap_buffers()` is `pb.window.swap_buffers(window)`. `tostring(window)`
shows its size and title, and `pairs(window)` lists its methods.]],
            example = [[
local window = pb.window.create(800, 600, "Game")
while not window:should_close() do
    -- ...
    window:swap_buffers()
    pb.window.poll_events()
end
window:destroy()]],
        },
    },
    functions = {
        {
            name = "create",
            summary = "Create a window (becomes the current one), returns window handle",
            summary_pt = "Cria uma janela (que vira a atual), retorna handle da janela",
            doc = [[
Create a new **GLFW window** with an OpenGL context.

Must be called **before** creating textures, fonts or shaders.
The new window becomes the **current** one (target of drawing, input and UI).
Several windows may exist at once: they share textures, fonts and shaders.
Use `make_current()` to switch between them.]],
            params = {
                { "width", "integer", "Window width in pixels" },
                { "height", "integer", "Window height in pixels" },
                { "title", "string", "Window title" },
            },
            returns = {
                { "Window?", "window", "The created window, or `nil` on failure" },
                { "string?", "error", "Error message if creation failed" },
            },
            example = "local window = pb.window.create(800, 600, \"My Game\")",
        },
        {
            name = "destroy",
            summary = "Destroy window and free resources (a new window can be created afterwards)",
            summary_pt = "Destroi a janela e libera recursos (dá para criar outra depois)",
            doc = [[
Destroy a window and **free all associated resources**.

Call this at the end of your program to clean up. A new window can be
created afterwards. Textures, fonts and shaders created while no other
window remains alive become invalid (`is_valid()` returns `false`); fonts
rebuild themselves automatically on the next window. If the destroyed
window was current, another live window becomes current.]],
            params = {
                { "window", "Window", "The window to destroy" },
            },
            example = "pb.window.destroy(window)",
        },
        {
            name = "should_close",
            summary = "Check if window should close",
            summary_pt = "Verifica se a janela deve fechar",
            doc = [[
Check if the window should close (e.g. user clicked the **X** button).

Typically used as the main loop condition.]],
            params = {
                { "window", "Window", "The window to check" },
            },
            returns = {
                { "boolean", "should_close", "`true` if the window should close" },
            },
            example = [[
while not pb.window.should_close(window) do
    -- game loop
end]],
        },
        {
            name = "close",
            summary = "Signal window to close",
            summary_pt = "Sinaliza que a janela deve fechar",
            doc = [[
Signal that the window should close.

After calling this, `should_close()` will return `true`.]],
            params = {
                { "window", "Window", "The window to close" },
            },
            example = [[
if pb.input.is_key_pressed(pb.input.KEY_ESCAPE) then
    pb.window.close(window)
end]],
        },
        {
            name = "swap_buffers",
            summary = "Present the rendered frame",
            summary_pt = "Apresenta o frame renderizado",
            doc = [[
Swap the **front and back buffers** (present the rendered frame).

Call once per frame at the **end** of the render loop.]],
            params = {
                { "window", "Window", "The window to swap buffers for" },
            },
        },
        {
            name = "poll_events",
            summary = "Process window events and start a new input frame (call once per frame)",
            summary_pt = "Processa os eventos da janela e inicia um novo frame de input (chame uma vez por frame)",
            doc = [[
Poll for pending window/input events.

Call **once per frame**, typically at the end of the loop. It also starts
a new input frame: the "just pressed/released" states, scroll and typed text
of `pb.input` refer to the events it delivered.]],
        },
        {
            name = "make_current",
            summary = "Target this window for drawing, input and UI (multi-window)",
            summary_pt = "Faz desenho, input e UI apontarem para esta janela (várias janelas)",
            doc = [[
Make the window's OpenGL context **current**.

Drawing (`renderer`, `texture`, `text`), `input` queries and `ui` always
target the current window. Only needed when you use more than one window.]],
            params = {
                { "window", "Window", "The window to make current" },
            },
            example = [[
pb.window.make_current(editor)
-- draw the editor...
pb.window.swap_buffers(editor)
pb.window.make_current(preview)
-- draw the preview...
pb.window.swap_buffers(preview)]],
        },
        {
            name = "is_current",
            summary = "Check if this window is the current target",
            summary_pt = "Verifica se esta janela é a atual",
            doc = "Check whether the window is the **current** one.",
            params = {
                { "window", "Window", "The window to check" },
            },
            returns = {
                { "boolean", "current", "`true` if drawing/input target this window" },
            },
        },
        {
            name = "get_framebuffer_size",
            summary = "Get drawable size in pixels (larger than `get_size` on HiDPI)",
            summary_pt = "Retorna o tamanho desenhável em pixels (maior que `get_size` em telas HiDPI)",
            doc = [[
Get the **framebuffer** size in pixels.

On HiDPI screens this is larger than `get_size()`. Use it when exact
pixels matter (e.g. `renderer.begin` for pixel-perfect drawing, `read_pixel`).]],
            params = {
                { "window", "Window", "The window to query" },
            },
            returns = {
                { "integer", "width", "Framebuffer width in pixels" },
                { "integer", "height", "Framebuffer height in pixels" },
            },
        },
        {
            name = "get_size",
            summary = "Get window dimensions",
            summary_pt = "Retorna as dimensões da janela",
            doc = "Get the current window size in pixels.",
            params = {
                { "window", "Window", "The window to query" },
            },
            returns = {
                { "integer", "width", "Window width in pixels" },
                { "integer", "height", "Window height in pixels" },
            },
            example = [[
local w, h = pb.window.get_size(window)
print("Window is " .. w .. "x" .. h)]],
        },
        {
            name = "set_size",
            summary = "Set window dimensions",
            summary_pt = "Define as dimensões da janela",
            doc = "Set the window size.",
            params = {
                { "window", "Window", "The window to modify" },
                { "width", "integer", "New width in pixels" },
                { "height", "integer", "New height in pixels" },
            },
        },
        {
            name = "set_title",
            summary = "Change window title",
            summary_pt = "Altera o título da janela",
            doc = "Set the window title text.",
            params = {
                { "window", "Window", "The window to modify" },
                { "title", "string", "The new window title" },
            },
        },
        {
            name = "get_handle",
            summary = "Get native GLFW handle",
            summary_pt = "Retorna o handle nativo do GLFW",
            doc = "Get the native **GLFW** window handle (for advanced / interop use).",
            params = {
                { "window", "Window", "The window" },
            },
            returns = {
                { "lightuserdata", "handle", "The GLFW window pointer (`GLFWwindow*`)" },
            },
        },
        {
            name = "set_vsync",
            summary = "Enable/disable VSync",
            summary_pt = "Habilita/desabilita VSync",
            doc = [[
Enable or disable **VSync** (vertical synchronization).

When enabled, the frame rate is capped to the monitor's refresh rate.]],
            params = {
                { "window", "Window", "The window" },
                { "enabled", "boolean", "`true` to enable VSync, `false` to disable" },
            },
        },
        {
            name = "get_vsync",
            summary = "Check if VSync is enabled",
            summary_pt = "Verifica se VSync está habilitado",
            doc = "Check if **VSync** is currently enabled.",
            params = {
                { "window", "Window", "The window" },
            },
            returns = {
                { "boolean", "vsync", "`true` if VSync is enabled" },
            },
        },
        {
            name = "set_fullscreen",
            summary = "Set fullscreen mode",
            summary_pt = "Define fullscreen",
            doc = "Set fullscreen or windowed mode.",
            params = {
                { "window", "Window", "The window" },
                { "fullscreen", "boolean", "`true` for fullscreen, `false` for windowed" },
            },
        },
        {
            name = "is_fullscreen",
            summary = "Check if fullscreen",
            summary_pt = "Verifica se está em fullscreen",
            doc = "Check if the window is in fullscreen mode.",
            params = {
                { "window", "Window", "The window" },
            },
            returns = {
                { "boolean", "fullscreen", "`true` if fullscreen" },
            },
        },
        {
            name = "toggle_fullscreen",
            summary = "Toggle fullscreen mode",
            summary_pt = "Alterna modo fullscreen",
            doc = "Toggle between fullscreen and windowed mode.",
            params = {
                { "window", "Window", "The window" },
            },
        },
        {
            name = "get_position",
            summary = "Get window position",
            summary_pt = "Retorna posição da janela",
            doc = "Get the window position on screen.",
            params = {
                { "window", "Window", "The window" },
            },
            returns = {
                { "integer", "x", "X position on screen" },
                { "integer", "y", "Y position on screen" },
            },
        },
        {
            name = "set_position",
            summary = "Set window position",
            summary_pt = "Define posição da janela",
            doc = "Set the window position on screen.",
            params = {
                { "window", "Window", "The window" },
                { "x", "integer", "X position on screen" },
                { "y", "integer", "Y position on screen" },
            },
        },
        {
            name = "focus",
            summary = "Focus the window",
            summary_pt = "Dá foco na janela",
            doc = "Bring the window to front and give it input **focus**.",
            params = {
                { "window", "Window", "The window to focus" },
            },
        },
        {
            name = "is_focused",
            summary = "Check if window has focus",
            summary_pt = "Verifica se a janela tem foco",
            doc = "Check if the window currently has input focus.",
            params = {
                { "window", "Window", "The window" },
            },
            returns = {
                { "boolean", "focused", "`true` if window has focus" },
            },
        },
        {
            name = "set_resizable",
            summary = "Enable/disable resize",
            summary_pt = "Habilita/desabilita redimensionamento",
            doc = "Enable or disable **window resizing** by the user.",
            params = {
                { "window", "Window", "The window" },
                { "resizable", "boolean", "`true` to allow resizing" },
            },
        },
        {
            name = "on_resize",
            summary = "Call `fn(width, height)` (framebuffer pixels) after a resize; `nil` removes it",
            summary_pt = "Chama `fn(largura, altura)` (pixels do framebuffer) após redimensionar; `nil` remove",
            doc = [[
Call `fn(width, height)` when the window's framebuffer is resized.

Called from `window.poll_events()` (not from inside GLFW), so errors raised
by `fn` propagate from `poll_events`. Pass `nil` to remove the callback.]],
            params = {
                { "window", "Window" },
                { "fn", "fun(width: integer, height: integer)|nil" },
            },
            example = "pb.window.on_resize(win, function(w, h) print(\"new size\", w, h) end)",
        },
        {
            name = "on_focus",
            summary = "Call `fn(focused)` when the window gains/loses focus",
            summary_pt = "Chama `fn(focada)` quando a janela ganha/perde o foco",
            doc = [[
Call `fn(focused)` when the window gains or loses keyboard focus.
Called from `window.poll_events()`; `nil` removes the callback.]],
            params = {
                { "window", "Window" },
                { "fn", "fun(focused: boolean)|nil" },
            },
        },
    },
}
