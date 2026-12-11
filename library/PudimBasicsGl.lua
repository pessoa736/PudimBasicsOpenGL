---@meta PudimBasicsGl
-- GENERATED FILE, do not edit: the source is api/*.lua.
-- Regenerate with `lua scripts/gen_api.lua` (see api/README.md).

---How much the library logs (see `pb.set_log_level`).
---@alias PudimBasicsGl.LogLevel
---| "none"  # nothing
---| "error"  # errors only
---| "warn"  # errors and warnings (default)
---| "info"  # also the OpenGL version and loaded assets
---| "debug"  # everything

---Settings and callbacks of `pb.run`. Every field is optional; unknown fields
---raise an error (a typo such as `updat` would otherwise be ignored).
---@class (exact) PudimBasicsGl.RunConfig
---@field title? string Window title (default `"PudimBasicsGl"`)
---@field width? integer Window width (default `800`)
---@field height? integer Window height (default `600`)
---@field resizable? boolean Let the user resize the window (default `true`)
---@field vsync? boolean Cap the frame rate to the monitor (default `true`)
---@field fullscreen? boolean Start in fullscreen (default `false`)
---@field clear_color? number[]|PudimBasicsGl.Color|false Background `{r, g, b, a?}` cleared every frame (default dark gray); `false` skips the clear
---@field fixed_dt? number Call `update` with this fixed step (seconds), as many times as needed per frame
---@field max_dt? number Longest frame time passed on, so a pause (debugger, dragging the window) does not make the game jump (default `0.25`)
---@field load? fun(window: PudimBasicsGl.Window) Called once, after the window and the renderer exist
---@field update? fun(dt: number) Called every frame (or every `fixed_dt`) with the elapsed seconds
---@field draw? fun(width: integer, height: integer) Called every frame between `renderer.begin` and `renderer.finish`; the size is in framebuffer pixels
---@field draw_ui? fun(width: integer, height: integer) Called after `draw` in screen space (`renderer.begin_ui`), for HUDs and `pb.ui` widgets
---@field resize? fun(width: integer, height: integer) The framebuffer was resized
---@field focus? fun(focused: boolean) The window gained or lost focus
---@field quit? fun() The window is closing (after the last frame, before it is destroyed)

---PudimBasicsGl: a small 2D graphics library for Lua on OpenGL.
---
---```lua
---local pb = require("PudimBasicsGl")
---```
---@class PudimBasicsGl
---@field window PudimBasicsGl.window Window management module
---@field renderer PudimBasicsGl.renderer 2D rendering module
---@field texture PudimBasicsGl.texture Texture loading and rendering module
---@field time PudimBasicsGl.time Time/delta time module
---@field input PudimBasicsGl.input Keyboard, mouse and gamepad input
---@field audio PudimBasicsGl.audio Audio loading and playback module
---@field text PudimBasicsGl.text Text rendering and font module
---@field camera PudimBasicsGl.camera 2D camera module
---@field shader PudimBasicsGl.shader Custom shader module
---@field math PudimBasicsGl.math Vectors, matrices and utility functions
---@field studio PudimBasicsGl.studio Tools for building editors, studios, and exporters
---@field ui PudimBasicsGl.ui Immediate-mode GUI module (panels, buttons, sliders, checkboxes, text inputs, layouts)
---@field VERSION string Library version, `"MAJOR.MINOR.PATCH"`
PudimBasicsGl = {}

---Set how much the library logs (always to **stderr**, never stdout).
---
---Default is `"warn"`. `"info"` also shows the OpenGL version and loaded
---assets. The `PB_LOG_LEVEL` environment variable sets the initial level.
---
---### Example
---```lua
---pb.set_log_level("info")
---```
---@param level PudimBasicsGl.LogLevel
function PudimBasicsGl.set_log_level(level) end

---Get the current log level.
---@return PudimBasicsGl.LogLevel level
function PudimBasicsGl.get_log_level() end

---Run a game with a ready-made main loop.
---
---Creates the window, initializes the renderer and calls your functions until
---the window closes; then it destroys the window and returns. Each frame it
---updates the time, polls events, calls `update(dt)`, clears the screen and
---calls `draw(width, height)` and `draw_ui(width, height)`.
---
---It is a thin layer written in Lua on top of the regular API: everything
---else (`pb.window`, `pb.renderer`, ...) works as usual inside the callbacks,
---and you can keep writing the loop yourself instead. To quit from code, call
---`pb.window.close(window)` with the window given to `load`.
---
---Errors raised by a callback close the window and propagate from `pb.run`
---with a traceback.
---
---### Example
---```lua
---local x = 100
---
---pb.run {
---    title = "My game",
---    update = function(dt)
---        if pb.input.is_key_pressed(pb.input.KEY_RIGHT) then x = x + 200 * dt end
---    end,
---    draw = function(w, h)
---        pb.renderer.rect_filled(x, h / 2 - 16, 32, 32, 1, 0.8, 0.2)
---    end,
---}
---```
---@param config PudimBasicsGl.RunConfig Window settings and callbacks
function PudimBasicsGl.run(config) end

--------------------------------------------------------------------------------
-- pb.window: Window management module
--------------------------------------------------------------------------------

---A window with its OpenGL context (userdata), made with `pb.window.create`.
---
---Every `pb.window` function that takes a window also works as a method:
---`window:swap_buffers()` is `pb.window.swap_buffers(window)`. `tostring(window)`
---shows its size and title, and `pairs(window)` lists its methods.
---
---### Example
---```lua
---local window = pb.window.create(800, 600, "Game")
---while not window:should_close() do
---    -- ...
---    window:swap_buffers()
---    pb.window.poll_events()
---end
---window:destroy()
---```
---@class PudimBasicsGl.Window
local Window = {}

---Destroy a window and **free all associated resources**.
---
---Call this at the end of your program to clean up. A new window can be
---created afterwards. Textures, fonts and shaders created while no other
---window remains alive become invalid (`is_valid()` returns `false`); fonts
---rebuild themselves automatically on the next window. If the destroyed
---window was current, another live window becomes current.
---
---Same as `pb.window.destroy(window)`.
---
---### Example
---```lua
---pb.window.destroy(window)
---```
function Window:destroy() end

---Check if the window should close (e.g. user clicked the **X** button).
---
---Typically used as the main loop condition.
---
---Same as `pb.window.should_close(window)`.
---
---### Example
---```lua
---while not pb.window.should_close(window) do
---    -- game loop
---end
---```
---@return boolean should_close `true` if the window should close
function Window:should_close() end

---Signal that the window should close.
---
---After calling this, `should_close()` will return `true`.
---
---Same as `pb.window.close(window)`.
---
---### Example
---```lua
---if pb.input.is_key_pressed(pb.input.KEY_ESCAPE) then
---    pb.window.close(window)
---end
---```
function Window:close() end

---Swap the **front and back buffers** (present the rendered frame).
---
---Call once per frame at the **end** of the render loop.
---
---Same as `pb.window.swap_buffers(window)`.
function Window:swap_buffers() end

---Make the window's OpenGL context **current**.
---
---Drawing (`renderer`, `texture`, `text`), `input` queries and `ui` always
---target the current window. Only needed when you use more than one window.
---
---Same as `pb.window.make_current(window)`.
---
---### Example
---```lua
---pb.window.make_current(editor)
----- draw the editor...
---pb.window.swap_buffers(editor)
---pb.window.make_current(preview)
----- draw the preview...
---pb.window.swap_buffers(preview)
---```
function Window:make_current() end

---Check whether the window is the **current** one.
---
---Same as `pb.window.is_current(window)`.
---@return boolean current `true` if drawing/input target this window
function Window:is_current() end

---Get the **framebuffer** size in pixels.
---
---On HiDPI screens this is larger than `get_size()`. Use it when exact
---pixels matter (e.g. `renderer.begin` for pixel-perfect drawing, `read_pixel`).
---
---Same as `pb.window.get_framebuffer_size(window)`.
---@return integer width Framebuffer width in pixels
---@return integer height Framebuffer height in pixels
function Window:get_framebuffer_size() end

---Get the current window size in pixels.
---
---Same as `pb.window.get_size(window)`.
---
---### Example
---```lua
---local w, h = pb.window.get_size(window)
---print("Window is " .. w .. "x" .. h)
---```
---@return integer width Window width in pixels
---@return integer height Window height in pixels
function Window:get_size() end

---Set the window size.
---
---Same as `pb.window.set_size(window, width, height)`.
---@param width integer New width in pixels
---@param height integer New height in pixels
function Window:set_size(width, height) end

---Set the window title text.
---
---Same as `pb.window.set_title(window, title)`.
---@param title string The new window title
function Window:set_title(title) end

---Get the native **GLFW** window handle (for advanced / interop use).
---
---Same as `pb.window.get_handle(window)`.
---@return lightuserdata handle The GLFW window pointer (`GLFWwindow*`)
function Window:get_handle() end

---Enable or disable **VSync** (vertical synchronization).
---
---When enabled, the frame rate is capped to the monitor's refresh rate.
---
---Same as `pb.window.set_vsync(window, enabled)`.
---@param enabled boolean `true` to enable VSync, `false` to disable
function Window:set_vsync(enabled) end

---Check if **VSync** is currently enabled.
---
---Same as `pb.window.get_vsync(window)`.
---@return boolean vsync `true` if VSync is enabled
function Window:get_vsync() end

---Set fullscreen or windowed mode.
---
---Same as `pb.window.set_fullscreen(window, fullscreen)`.
---@param fullscreen boolean `true` for fullscreen, `false` for windowed
function Window:set_fullscreen(fullscreen) end

---Check if the window is in fullscreen mode.
---
---Same as `pb.window.is_fullscreen(window)`.
---@return boolean fullscreen `true` if fullscreen
function Window:is_fullscreen() end

---Toggle between fullscreen and windowed mode.
---
---Same as `pb.window.toggle_fullscreen(window)`.
function Window:toggle_fullscreen() end

---Get the window position on screen.
---
---Same as `pb.window.get_position(window)`.
---@return integer x X position on screen
---@return integer y Y position on screen
function Window:get_position() end

---Set the window position on screen.
---
---Same as `pb.window.set_position(window, x, y)`.
---@param x integer X position on screen
---@param y integer Y position on screen
function Window:set_position(x, y) end

---Bring the window to front and give it input **focus**.
---
---Same as `pb.window.focus(window)`.
function Window:focus() end

---Check if the window currently has input focus.
---
---Same as `pb.window.is_focused(window)`.
---@return boolean focused `true` if window has focus
function Window:is_focused() end

---Enable or disable **window resizing** by the user.
---
---Same as `pb.window.set_resizable(window, resizable)`.
---@param resizable boolean `true` to allow resizing
function Window:set_resizable(resizable) end

---Call `fn(width, height)` when the window's framebuffer is resized.
---
---Called from `window.poll_events()` (not from inside GLFW), so errors raised
---by `fn` propagate from `poll_events`. Pass `nil` to remove the callback.
---
---Same as `pb.window.on_resize(window, fn)`.
---
---### Example
---```lua
---pb.window.on_resize(win, function(w, h) print("new size", w, h) end)
---```
---@param fn fun(width: integer, height: integer)|nil
function Window:on_resize(fn) end

---Call `fn(focused)` when the window gains or loses keyboard focus.
---Called from `window.poll_events()`; `nil` removes the callback.
---
---Same as `pb.window.on_focus(window, fn)`.
---@param fn fun(focused: boolean)|nil
function Window:on_focus(fn) end

---Window management module
---@class PudimBasicsGl.window
PudimBasicsGl.window = {}

---Create a new **GLFW window** with an OpenGL context.
---
---Must be called **before** creating textures, fonts or shaders.
---The new window becomes the **current** one (target of drawing, input and UI).
---Several windows may exist at once: they share textures, fonts and shaders.
---Use `make_current()` to switch between them.
---
---### Example
---```lua
---local window = pb.window.create(800, 600, "My Game")
---```
---@param width integer Window width in pixels
---@param height integer Window height in pixels
---@param title string Window title
---@return PudimBasicsGl.Window? window The created window, or `nil` on failure
---@return string? error Error message if creation failed
function PudimBasicsGl.window.create(width, height, title) end

---Destroy a window and **free all associated resources**.
---
---Call this at the end of your program to clean up. A new window can be
---created afterwards. Textures, fonts and shaders created while no other
---window remains alive become invalid (`is_valid()` returns `false`); fonts
---rebuild themselves automatically on the next window. If the destroyed
---window was current, another live window becomes current.
---
---### Example
---```lua
---pb.window.destroy(window)
---```
---@param window PudimBasicsGl.Window The window to destroy
function PudimBasicsGl.window.destroy(window) end

---Check if the window should close (e.g. user clicked the **X** button).
---
---Typically used as the main loop condition.
---
---### Example
---```lua
---while not pb.window.should_close(window) do
---    -- game loop
---end
---```
---@param window PudimBasicsGl.Window The window to check
---@return boolean should_close `true` if the window should close
function PudimBasicsGl.window.should_close(window) end

---Signal that the window should close.
---
---After calling this, `should_close()` will return `true`.
---
---### Example
---```lua
---if pb.input.is_key_pressed(pb.input.KEY_ESCAPE) then
---    pb.window.close(window)
---end
---```
---@param window PudimBasicsGl.Window The window to close
function PudimBasicsGl.window.close(window) end

---Swap the **front and back buffers** (present the rendered frame).
---
---Call once per frame at the **end** of the render loop.
---@param window PudimBasicsGl.Window The window to swap buffers for
function PudimBasicsGl.window.swap_buffers(window) end

---Poll for pending window/input events.
---
---Call **once per frame**, typically at the end of the loop. It also starts
---a new input frame: the "just pressed/released" states, scroll and typed text
---of `pb.input` refer to the events it delivered.
function PudimBasicsGl.window.poll_events() end

---Make the window's OpenGL context **current**.
---
---Drawing (`renderer`, `texture`, `text`), `input` queries and `ui` always
---target the current window. Only needed when you use more than one window.
---
---### Example
---```lua
---pb.window.make_current(editor)
----- draw the editor...
---pb.window.swap_buffers(editor)
---pb.window.make_current(preview)
----- draw the preview...
---pb.window.swap_buffers(preview)
---```
---@param window PudimBasicsGl.Window The window to make current
function PudimBasicsGl.window.make_current(window) end

---Check whether the window is the **current** one.
---@param window PudimBasicsGl.Window The window to check
---@return boolean current `true` if drawing/input target this window
function PudimBasicsGl.window.is_current(window) end

---Get the **framebuffer** size in pixels.
---
---On HiDPI screens this is larger than `get_size()`. Use it when exact
---pixels matter (e.g. `renderer.begin` for pixel-perfect drawing, `read_pixel`).
---@param window PudimBasicsGl.Window The window to query
---@return integer width Framebuffer width in pixels
---@return integer height Framebuffer height in pixels
function PudimBasicsGl.window.get_framebuffer_size(window) end

---Get the current window size in pixels.
---
---### Example
---```lua
---local w, h = pb.window.get_size(window)
---print("Window is " .. w .. "x" .. h)
---```
---@param window PudimBasicsGl.Window The window to query
---@return integer width Window width in pixels
---@return integer height Window height in pixels
function PudimBasicsGl.window.get_size(window) end

---Set the window size.
---@param window PudimBasicsGl.Window The window to modify
---@param width integer New width in pixels
---@param height integer New height in pixels
function PudimBasicsGl.window.set_size(window, width, height) end

---Set the window title text.
---@param window PudimBasicsGl.Window The window to modify
---@param title string The new window title
function PudimBasicsGl.window.set_title(window, title) end

---Get the native **GLFW** window handle (for advanced / interop use).
---@param window PudimBasicsGl.Window The window
---@return lightuserdata handle The GLFW window pointer (`GLFWwindow*`)
function PudimBasicsGl.window.get_handle(window) end

---Enable or disable **VSync** (vertical synchronization).
---
---When enabled, the frame rate is capped to the monitor's refresh rate.
---@param window PudimBasicsGl.Window The window
---@param enabled boolean `true` to enable VSync, `false` to disable
function PudimBasicsGl.window.set_vsync(window, enabled) end

---Check if **VSync** is currently enabled.
---@param window PudimBasicsGl.Window The window
---@return boolean vsync `true` if VSync is enabled
function PudimBasicsGl.window.get_vsync(window) end

---Set fullscreen or windowed mode.
---@param window PudimBasicsGl.Window The window
---@param fullscreen boolean `true` for fullscreen, `false` for windowed
function PudimBasicsGl.window.set_fullscreen(window, fullscreen) end

---Check if the window is in fullscreen mode.
---@param window PudimBasicsGl.Window The window
---@return boolean fullscreen `true` if fullscreen
function PudimBasicsGl.window.is_fullscreen(window) end

---Toggle between fullscreen and windowed mode.
---@param window PudimBasicsGl.Window The window
function PudimBasicsGl.window.toggle_fullscreen(window) end

---Get the window position on screen.
---@param window PudimBasicsGl.Window The window
---@return integer x X position on screen
---@return integer y Y position on screen
function PudimBasicsGl.window.get_position(window) end

---Set the window position on screen.
---@param window PudimBasicsGl.Window The window
---@param x integer X position on screen
---@param y integer Y position on screen
function PudimBasicsGl.window.set_position(window, x, y) end

---Bring the window to front and give it input **focus**.
---@param window PudimBasicsGl.Window The window to focus
function PudimBasicsGl.window.focus(window) end

---Check if the window currently has input focus.
---@param window PudimBasicsGl.Window The window
---@return boolean focused `true` if window has focus
function PudimBasicsGl.window.is_focused(window) end

---Enable or disable **window resizing** by the user.
---@param window PudimBasicsGl.Window The window
---@param resizable boolean `true` to allow resizing
function PudimBasicsGl.window.set_resizable(window, resizable) end

---Call `fn(width, height)` when the window's framebuffer is resized.
---
---Called from `window.poll_events()` (not from inside GLFW), so errors raised
---by `fn` propagate from `poll_events`. Pass `nil` to remove the callback.
---
---### Example
---```lua
---pb.window.on_resize(win, function(w, h) print("new size", w, h) end)
---```
---@param window PudimBasicsGl.Window
---@param fn fun(width: integer, height: integer)|nil
function PudimBasicsGl.window.on_resize(window, fn) end

---Call `fn(focused)` when the window gains or loses keyboard focus.
---Called from `window.poll_events()`; `nil` removes the callback.
---@param window PudimBasicsGl.Window
---@param fn fun(focused: boolean)|nil
function PudimBasicsGl.window.on_focus(window, fn) end

--------------------------------------------------------------------------------
-- pb.renderer: 2D rendering module
--------------------------------------------------------------------------------

---A list of points: flat `{x1, y1, x2, y2, ...}` or nested `{{x, y}, ...}`.
---@alias PudimBasicsGl.PointList number[]|number[][]

---@alias PudimBasicsGl.BlendMode
---| "alpha"  # normal transparency (default)
---| "add"  # additive: glow, light, particles
---| "multiply"  # darken: shadows, tinting
---| "premultiplied"  # colors already multiplied by alpha (e.g. render targets drawn again)
---| "none"  # overwrite, alpha ignored

---A color with components from `0` to `1`, as made by `pb.renderer.color`.
---Drawing functions take either one `Color` table or the `r, g, b, a?` numbers.
---@class PudimBasicsGl.Color
---@field r number Red component (0.0 - 1.0)
---@field g number Green component (0.0 - 1.0)
---@field b number Blue component (0.0 - 1.0)
---@field a number? Alpha component (0.0 - 1.0), defaults to 1.0

---OpenGL driver information returned by `pb.renderer.get_info` (empty without a window).
---@class PudimBasicsGl.RendererInfo
---@field version string OpenGL version, e.g. `"4.6 (Core Profile) Mesa 26.0.1"`
---@field renderer string GPU name, e.g. `"AMD Radeon RX 6600"`
---@field vendor string Driver vendor
---@field glsl_version string Shading language version

---2D rendering module
---@class PudimBasicsGl.renderer
PudimBasicsGl.renderer = {}

---Predefined colors (`Color` tables). Read-only by convention: copy before changing one.
---@class PudimBasicsGl.renderer.colors
PudimBasicsGl.renderer.colors = {}

---`{ r = 1.0, g = 1.0, b = 1.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.WHITE = { r = 1.0, g = 1.0, b = 1.0, a = 1.0 }
---`{ r = 0.0, g = 0.0, b = 0.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.BLACK = { r = 0.0, g = 0.0, b = 0.0, a = 1.0 }
---`{ r = 1.0, g = 0.0, b = 0.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.RED = { r = 1.0, g = 0.0, b = 0.0, a = 1.0 }
---`{ r = 0.0, g = 1.0, b = 0.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.GREEN = { r = 0.0, g = 1.0, b = 0.0, a = 1.0 }
---`{ r = 0.0, g = 0.0, b = 1.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.BLUE = { r = 0.0, g = 0.0, b = 1.0, a = 1.0 }
---`{ r = 1.0, g = 1.0, b = 0.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.YELLOW = { r = 1.0, g = 1.0, b = 0.0, a = 1.0 }
---`{ r = 0.0, g = 1.0, b = 1.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.CYAN = { r = 0.0, g = 1.0, b = 1.0, a = 1.0 }
---`{ r = 1.0, g = 0.0, b = 1.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.MAGENTA = { r = 1.0, g = 0.0, b = 1.0, a = 1.0 }
---`{ r = 1.0, g = 0.5, b = 0.0, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.ORANGE = { r = 1.0, g = 0.5, b = 0.0, a = 1.0 }
---`{ r = 0.5, g = 0.0, b = 0.5, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.PURPLE = { r = 0.5, g = 0.0, b = 0.5, a = 1.0 }
---`{ r = 0.5, g = 0.5, b = 0.5, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.GRAY = { r = 0.5, g = 0.5, b = 0.5, a = 1.0 }
---`{ r = 0.25, g = 0.25, b = 0.25, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.DARK_GRAY = { r = 0.25, g = 0.25, b = 0.25, a = 1.0 }
---`{ r = 0.75, g = 0.75, b = 0.75, a = 1.0 }`
---@type PudimBasicsGl.Color
PudimBasicsGl.renderer.colors.LIGHT_GRAY = { r = 0.75, g = 0.75, b = 0.75, a = 1.0 }

---Initialize the **OpenGL renderer** for the current window.
---
---Creates the built-in shaders and buffers. Optional: they are also created
---on first use, but calling it right after `window.create` reports driver /
---shader problems early instead of drawing nothing.
---
---### Example
---```lua
---local window = pb.window.create(800, 600, "Game")
---assert(pb.renderer.init())
---```
---@return boolean? ok `true` on success, `nil` on failure
---@return string? error Error message (e.g. shader compile log) on failure
function PudimBasicsGl.renderer.init() end

---Clear the screen with a solid color.
---
---Call at the **beginning** of each frame before drawing.
---
---### Example
---```lua
---pb.renderer.clear(0.1, 0.1, 0.15, 1.0)  -- dark blue-gray
---```
---@param r number Red component (`0.0` – `1.0`)
---@param g number Green component (`0.0` – `1.0`)
---@param b number Blue component (`0.0` – `1.0`)
---@param a number? Alpha component (`0.0` – `1.0`), defaults to `1.0`
function PudimBasicsGl.renderer.clear(r, g, b, a) end

---Begin a **2D rendering batch** with camera-aware projection.
---
---Sets up the projection matrix using the current camera state.
---All draw calls between `begin()` and `finish()` are batched
---for efficient rendering.
---
---### Example
---```lua
---local w, h = pb.window.get_size(window)
---pb.renderer.begin(w, h)
----- draw stuff...
---pb.renderer.finish()
---```
---@param width integer Screen/viewport width
---@param height integer Screen/viewport height
function PudimBasicsGl.renderer.begin(width, height) end

---End the 2D rendering batch and **flush** all pending geometry to the GPU.
---
---Pair with `pb.renderer.begin()`.
function PudimBasicsGl.renderer.finish() end

---Flush the current primitive batch **without** ending the render pass.
---
---Useful when you need to force draw order between different batch types
---(primitives → textures → text). With auto-flush batch switching this is
---rarely needed.
function PudimBasicsGl.renderer.flush() end

---Draw a single **pixel** (point).
---
---Size can be changed with `set_point_size()`.
---@param x number X coordinate
---@param y number Y coordinate
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.pixel(x, y, r, g, b, a) end

---Draw a **line** between two points.
---
---Width can be changed with `set_line_width()`.
---
---### Example
---```lua
---pb.renderer.line(0, 0, 100, 100, 1.0, 0.0, 0.0, 1.0)  -- red diagonal
---```
---@param x1 number Start X coordinate
---@param y1 number Start Y coordinate
---@param x2 number End X coordinate
---@param y2 number End Y coordinate
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.line(x1, y1, x2, y2, r, g, b, a) end

---Draw a **rectangle outline** (wireframe).
---
---### Example
---```lua
---pb.renderer.rect(10, 10, 200, 100, 0.0, 1.0, 0.0, 1.0)  -- green outline
---```
---@param x number X coordinate (top-left)
---@param y number Y coordinate (top-left)
---@param width number Rectangle width
---@param height number Rectangle height
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.rect(x, y, width, height, r, g, b, a) end

---Draw a **filled rectangle**.
---
---### Example
---```lua
---pb.renderer.rect_filled(50, 50, 120, 80, 0.2, 0.5, 0.9, 1.0)
---```
---@param x number X coordinate (top-left)
---@param y number Y coordinate (top-left)
---@param width number Rectangle width
---@param height number Rectangle height
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.rect_filled(x, y, width, height, r, g, b, a) end

---Draw a **circle outline**.
---@param cx number Center X coordinate
---@param cy number Center Y coordinate
---@param radius number Circle radius in pixels
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.circle(cx, cy, radius, r, g, b, a) end

---Draw a **filled circle**.
---
---### Example
---```lua
---pb.renderer.circle_filled(200, 200, 50, 1.0, 0.5, 0.0, 1.0)  -- orange
---```
---@param cx number Center X coordinate
---@param cy number Center Y coordinate
---@param radius number Circle radius in pixels
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.circle_filled(cx, cy, radius, r, g, b, a) end

---Draw a **triangle outline**.
---@param x1 number First vertex X
---@param y1 number First vertex Y
---@param x2 number Second vertex X
---@param y2 number Second vertex Y
---@param x3 number Third vertex X
---@param y3 number Third vertex Y
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.triangle(x1, y1, x2, y2, x3, y3, r, g, b, a) end

---Draw a **filled triangle**.
---
---### Example
---```lua
---pb.renderer.triangle_filled(100, 10, 50, 90, 150, 90, 0.0, 0.8, 0.3, 1.0)
---```
---@param x1 number First vertex X
---@param y1 number First vertex Y
---@param x2 number Second vertex X
---@param y2 number Second vertex Y
---@param x3 number Third vertex X
---@param y3 number Third vertex Y
---@param r number|PudimBasicsGl.Color Red component or `Color` table
---@param g number? Green component (if `r` is number)
---@param b number? Blue component (if `r` is number)
---@param a number? Alpha component (if `r` is number)
function PudimBasicsGl.renderer.triangle_filled(x1, y1, x2, y2, x3, y3, r, g, b, a) end

---Set the **point size** for `pixel()` drawing.
---@param size number Point size in pixels (default `1.0`, minimum `1.0`)
function PudimBasicsGl.renderer.set_point_size(size) end

---Get the current point size.
---@return number size Point size in pixels
function PudimBasicsGl.renderer.get_point_size() end

---Set the **line width** for `line()` and outline drawing
---(`rect`, `circle`, `triangle`).
---
---Widths above `1` are drawn as triangles, so they work on every driver
---(the OpenGL core profile has no wide lines). Lines use butt caps; `rect`
---and `circle` outlines are centered on the shape's edge.
---@param width number Line width in pixels (default `1.0`, minimum `1.0`)
function PudimBasicsGl.renderer.set_line_width(width) end

---Get the current line width.
---@return number width Line width in pixels
function PudimBasicsGl.renderer.get_line_width() end

---Draw an open line through the points (uses `set_line_width`).
---@param points PudimBasicsGl.PointList At least 2 points
---@param r number|PudimBasicsGl.Color Red (`0`–`1`) or a color table
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.polyline(points, r, g, b, a) end

---Draw the outline of a closed polygon.
---@param points PudimBasicsGl.PointList At least 2 points
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.polygon(points, r, g, b, a) end

---Fill a simple polygon, convex **or concave** (no self-intersections).
---
---### Example
---```lua
---pb.renderer.polygon_filled({ 0,0, 100,0, 100,40, 40,40, 40,100, 0,100 }, 1, 0.5, 0)  -- an "L"
---```
---@param points PudimBasicsGl.PointList At least 3 points
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.polygon_filled(points, r, g, b, a) end

---Draw an arc. Angles in **degrees**: `0` points right (+x) and angles grow
---clockwise on screen (y points down), so `0 → 90` is the bottom-right quarter.
---@param cx number
---@param cy number
---@param radius number
---@param start_deg number
---@param end_deg number
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.arc(cx, cy, radius, start_deg, end_deg, r, g, b, a) end

---Fill a pie slice (same angle convention as `arc`).
---@param cx number
---@param cy number
---@param radius number
---@param start_deg number
---@param end_deg number
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.arc_filled(cx, cy, radius, start_deg, end_deg, r, g, b, a) end

---Draw a rounded rectangle outline. `radius` is clamped to half the smaller side.
---@param x number
---@param y number
---@param w number
---@param h number
---@param radius number
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.rect_rounded(x, y, w, h, radius, r, g, b, a) end

---Fill a rounded rectangle.
---@param x number
---@param y number
---@param w number
---@param h number
---@param radius number
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function PudimBasicsGl.renderer.rect_rounded_filled(x, y, w, h, radius, r, g, b, a) end

---Set how new pixels combine with what is already drawn (pending draws are
---flushed first). Applies to primitives, textures and text.
---@param mode PudimBasicsGl.BlendMode
function PudimBasicsGl.renderer.set_blend_mode(mode) end

---Current blend mode
---@return PudimBasicsGl.BlendMode mode
function PudimBasicsGl.renderer.get_blend_mode() end

---Draw into a texture made with `pb.texture.create_target` instead of the
---window; `nil` goes back to the window.
---
---Pending draws are flushed; viewport and projection follow the target size
---(the camera still applies; use `begin_ui` for plain pixels). `read_pixel`
---reads the target while it is bound. `renderer.finish()` also returns to the
---window.
---
---### Example
---```lua
---local canvas = pb.texture.create_target(320, 180)
----- each frame:
---pb.renderer.begin(w, h)
---pb.renderer.set_target(canvas)
---pb.renderer.clear(0, 0, 0, 0)
---draw_world()
---pb.renderer.set_target(nil)
---canvas:draw(0, 0, w, h)       -- scaled up (use canvas:set_filter("nearest") for pixel art)
---pb.renderer.finish()
---```
---@param texture PudimBasicsGl.Texture|nil
---@return true|nil ok
---@return string? error
function PudimBasicsGl.renderer.set_target(texture) end

---The texture currently drawn into, or `nil` for the window.
---@return PudimBasicsGl.Texture|nil
function PudimBasicsGl.renderer.get_target() end

---Create a `Color` table from float components.
---
---### Example
---```lua
---local red = pb.renderer.color(1.0, 0.0, 0.0)
---local hex = pb.renderer.color(0xFF6600)  -- from hex
---```
---@param r number|integer Red (`0.0`–`1.0`) or hex integer (`0xRRGGBB`)
---@param g number? Green (`0.0`–`1.0`)
---@param b number? Blue (`0.0`–`1.0`)
---@param a number? Alpha (`0.0`–`1.0`), defaults to `1.0`
---@return PudimBasicsGl.Color color The color table
function PudimBasicsGl.renderer.color(r, g, b, a) end

---Create a `Color` table from **integer** values `0`–`255`.
---
---### Example
---```lua
---local coral = pb.renderer.color255(255, 127, 80)
---```
---@param r integer Red component (`0`–`255`)
---@param g integer Green component (`0`–`255`)
---@param b integer Blue component (`0`–`255`)
---@param a integer? Alpha component (`0`–`255`), defaults to `255`
---@return PudimBasicsGl.Color color The color table (internally converted to `0.0`–`1.0`)
function PudimBasicsGl.renderer.color255(r, g, b, a) end

---Unpack a `Color` table into four float values.
---
---### Example
---```lua
---local r, g, b, a = pb.renderer.color_unpack(pb.renderer.colors.RED)
---```
---@param color PudimBasicsGl.Color The color table to unpack
---@return number r Red (`0.0`–`1.0`)
---@return number g Green (`0.0`–`1.0`)
---@return number b Blue (`0.0`–`1.0`)
---@return number a Alpha (`0.0`–`1.0`)
function PudimBasicsGl.renderer.color_unpack(color) end

---Set the default clear color used by `clear()`.
---@param r number Red (`0.0`–`1.0`)
---@param g number Green (`0.0`–`1.0`)
---@param b number Blue (`0.0`–`1.0`)
---@param a number? Alpha (`0.0`–`1.0`), defaults to `1.0`
function PudimBasicsGl.renderer.set_clear_color(r, g, b, a) end

---Enable or disable **depth testing**.
---
---> **Note:** Depth testing is disabled by default in this 2D engine.
---@param enable boolean `true` to enable, `false` to disable
function PudimBasicsGl.renderer.enable_depth_test(enable) end

---Enable or disable **alpha blending**.
---
---Blending is enabled by default with `SRC_ALPHA, ONE_MINUS_SRC_ALPHA`.
---Same as `set_blend_mode(enable and "alpha" or "none")`.
---@param enable boolean `true` to enable, `false` to disable
function PudimBasicsGl.renderer.enable_blend(enable) end

---Set the OpenGL **viewport** rectangle.
---@param x integer Viewport X offset
---@param y integer Viewport Y offset
---@param width integer Viewport width
---@param height integer Viewport height
function PudimBasicsGl.renderer.set_viewport(x, y, width, height) end

---Get **OpenGL** driver information.
---
---### Example
---```lua
---local info = pb.renderer.get_info()
---print(info.version)   -- e.g. "4.6 (Core Profile) Mesa 26.0.1"
---print(info.renderer)  -- e.g. "AMD Radeon RX 6600"
---```
---@return PudimBasicsGl.RendererInfo info `version`, `renderer`, `vendor` and `glsl_version`
function PudimBasicsGl.renderer.get_info() end

---Start **UI rendering mode** (screen-space, ignores camera).
---
---Everything drawn between `begin_ui()` and `end_ui()` stays fixed on screen,
---unaffected by camera position, zoom or rotation.
---Useful for **HUD**, health bars, score display, menus, etc.
---
---### Example
---```lua
---pb.renderer.begin_ui(W, H)
----- draw HUD elements here (fixed on screen)
---pb.renderer.end_ui()
---```
---@param width integer Screen width in pixels
---@param height integer Screen height in pixels
function PudimBasicsGl.renderer.begin_ui(width, height) end

---End **UI rendering mode** and restore camera-based projection.
function PudimBasicsGl.renderer.end_ui() end

---Draw a filled rectangle with a **vertical gradient** (top → bottom).
---
---### Example
---```lua
---pb.renderer.rect_gradient(0, 0, 800, 600,
---    0.1, 0.1, 0.3, 1.0,   -- top: dark blue
---    0.0, 0.0, 0.0, 1.0)   -- bottom: black
---```
---@param x number X position
---@param y number Y position
---@param width number Rectangle width
---@param height number Rectangle height
---@param top_r number|PudimBasicsGl.Color Top color red (`0.0`–`1.0`) or a `Color` table
---@param top_g? number Top color green
---@param top_b? number Top color blue
---@param top_a? number Top color alpha
---@param bot_r? number|PudimBasicsGl.Color Bottom color red (`0.0`–`1.0`) or a `Color` table
---@param bot_g? number Bottom color green
---@param bot_b? number Bottom color blue
---@param bot_a? number Bottom color alpha
---@overload fun(x: number, y: number, width: number, height: number, top_color: PudimBasicsGl.Color, bottom_color: PudimBasicsGl.Color)
function PudimBasicsGl.renderer.rect_gradient(x, y, width, height, top_r, top_g, top_b, top_a, bot_r, bot_g, bot_b, bot_a) end

---Read a pixel's color from the **framebuffer** (GPU readback).
---
---Useful for automated testing or color picking. Coordinates use
---**top-left** origin (the Y-flip is handled internally) and are
---**framebuffer pixels** (see `window.get_framebuffer_size`). Pending
---batches are flushed first, so everything drawn so far is visible.
---
---### Example
---```lua
---local r, g, b, a = pb.renderer.read_pixel(100, 50, screen_height)
---```
---@param x integer X coordinate (screen-space)
---@param y integer Y coordinate (screen-space, top-left origin)
---@param screen_height integer Height of the screen (needed for OpenGL Y-flip)
---@return integer r Red (`0`–`255`)
---@return integer g Green (`0`–`255`)
---@return integer b Blue (`0`–`255`)
---@return integer a Alpha (`0`–`255`)
function PudimBasicsGl.renderer.read_pixel(x, y, screen_height) end

--------------------------------------------------------------------------------
-- pb.texture: Texture loading and rendering module
--------------------------------------------------------------------------------

---How a texture is sampled when drawn bigger or smaller than its size.
---@alias PudimBasicsGl.TextureFilter
---| "nearest"  # sharp pixels, for pixel art (default)
---| "linear"  # smooth

---What UVs outside `0..1` show (see `texture:draw_quad`).
---@alias PudimBasicsGl.TextureWrap
---| "clamp"  # repeat the edge pixels (default)
---| "repeat"  # tile the texture
---| "mirror"  # tile it, mirroring every other copy

---An image on the GPU (userdata), made with `pb.texture.load`, `create` or
---`create_target`. Freed by the garbage collector or by `destroy()`.
---
---Drawing methods use the current window and batch with the other draws.
---After `destroy()` they do nothing. `tostring(texture)` shows its size.
---
---### Example
---```lua
---local player = assert(pb.texture.load("assets/player.png"))
---player:draw(100, 100)                    -- original size
---player:draw(100, 100, 64, 64)            -- scaled
---player:draw_ex(200, 100, 64, 64, 45)     -- rotated 45 degrees around its center
---```
---@class PudimBasicsGl.Texture
local Texture = {}

---Draw the texture with its top-left corner at `(x, y)`.
---@param x number Left edge
---@param y number Top edge
---@param width? number Drawn width (default: the texture width)
---@param height? number Drawn height (default: the texture height)
function Texture:draw(x, y, width, height) end

---Draw the texture multiplied by a color (`1, 1, 1` keeps the original colors).
---@param x number
---@param y number
---@param width number
---@param height number
---@param r number Red multiplier (`0`–`1`)
---@param g number Green multiplier
---@param b number Blue multiplier
---@param a? number Opacity (default `1`)
function Texture:draw_tinted(x, y, width, height, r, g, b, a) end

---Draw the texture rotated around its center.
---@param x number
---@param y number
---@param width number
---@param height number
---@param angle number Degrees, clockwise on screen
function Texture:draw_rotated(x, y, width, height, angle) end

---Draw with rotation around any origin and a tint.
---
---The origin is relative to the drawn size: `0, 0` is the top-left corner,
---`0.5, 0.5` (default) the center, `1, 1` the bottom-right corner.
---@param x number
---@param y number
---@param width number
---@param height number
---@param angle number Degrees, clockwise on screen
---@param origin_x? number Rotation origin, `0`–`1` (default `0.5`)
---@param origin_y? number Rotation origin, `0`–`1` (default `0.5`)
---@param r? number Tint (default `1`)
---@param g? number
---@param b? number
---@param a? number
function Texture:draw_ex(x, y, width, height, angle, origin_x, origin_y, r, g, b, a) end

---Draw part of the texture (a sprite sheet frame) into the rectangle `x, y, width, height`.
---
---### Example
---```lua
----- 4 frames of 32x32 side by side
---local frame = math.floor(pb.time.get() * 8) % 4
---sheet:draw_region(x, y, 64, 64, frame * 32, 0, 32, 32)
---```
---@param x number
---@param y number
---@param width number
---@param height number
---@param src_x number Left of the region, in texture pixels
---@param src_y number Top of the region, in texture pixels
---@param src_width number
---@param src_height number
function Texture:draw_region(x, y, width, height, src_x, src_y, src_width, src_height) end

---`draw_region` with the rotation, origin and tint of `draw_ex`.
---@param x number
---@param y number
---@param width number
---@param height number
---@param src_x number
---@param src_y number
---@param src_width number
---@param src_height number
---@param angle? number Degrees (default `0`)
---@param origin_x? number Default `0.5`
---@param origin_y? number Default `0.5`
---@param r? number
---@param g? number
---@param b? number
---@param a? number
function Texture:draw_region_ex(x, y, width, height, src_x, src_y, src_width, src_height, angle, origin_x, origin_y, r, g, b, a) end

---Draw the texture on any four-sided shape (skew, perspective tricks, tiling).
---
---`points = {x1,y1, x2,y2, x3,y3, x4,y4}` in order around the shape (e.g.
---top-left, top-right, bottom-right, bottom-left) and `uvs` the matching
---texture coordinates in `0..1` (default: the whole texture). UVs above `1`
---tile the texture when its wrap is `"repeat"`.
---@param points number[] 8 numbers
---@param uvs? number[] 8 numbers
---@param r? number
---@param g? number
---@param b? number
---@param a? number
function Texture:draw_quad(points, uvs, r, g, b, a) end

---Size in pixels (`nil, nil` after `destroy()`).
---@return integer width
---@return integer height
function Texture:get_size() end

---Width in pixels (`0` after `destroy()`).
---@return integer width
function Texture:get_width() end

---Height in pixels (`0` after `destroy()`).
---@return integer height
function Texture:get_height() end

---Choose how the texture looks when scaled.
---@param filter PudimBasicsGl.TextureFilter
function Texture:set_filter(filter) end

---Choose what UVs outside `0..1` show.
---@param wrap PudimBasicsGl.TextureWrap
function Texture:set_wrap(wrap) end

---`false` after `destroy()` or once every window it could be drawn in is gone.
---@return boolean
function Texture:is_valid() end

---`true` for textures made with `pb.texture.create_target`.
---@return boolean
function Texture:is_target() end

---Free the GPU memory now instead of waiting for the garbage collector.
function Texture:destroy() end

---Texture loading and rendering module
---@class PudimBasicsGl.texture
PudimBasicsGl.texture = {}

---Load a texture from an image file.
---
---Supports **PNG**, **JPG**, **BMP**, **TGA** and other formats via `stb_image`.
---
---Returns `nil, error_string` on failure (does **not** throw).
---
---### Example
---```lua
---local tex, err = pb.texture.load("assets/player.png")
---if not tex then print("Error: " .. err) end
---```
---@param filepath string Path to the image file
---@return PudimBasicsGl.Texture? texture The loaded texture, or `nil` on failure
---@return string? error Error message if loading failed
---@overload fun(self: PudimBasicsGl.texture, filepath: string): PudimBasicsGl.Texture?
function PudimBasicsGl.texture.load(filepath) end

---Load a texture with **chroma key** transparency.
---
---Pixels matching the `(r, g, b)` color are made fully transparent.
---Useful for sprite sheets that use a solid background color instead of alpha.
---
---### Example
---```lua
----- Make magenta (255, 0, 255) pixels transparent
---local tex = pb.texture.load_with_colorkey("sprite.bmp", 255, 0, 255)
---```
---@param filepath string Path to the image file
---@param r integer Red component of the chroma key (`0`–`255`)
---@param g integer Green component of the chroma key (`0`–`255`)
---@param b integer Blue component of the chroma key (`0`–`255`)
---@return PudimBasicsGl.Texture? texture The loaded texture, or `nil` on failure
---@return string? error Error message if loading failed
---@overload fun(self: PudimBasicsGl.texture, filepath: string, r: integer, g: integer, b: integer): PudimBasicsGl.Texture?
function PudimBasicsGl.texture.load_with_colorkey(filepath, r, g, b) end

---Create an **empty texture** with optional RGBA pixel data.
---
---### Example
---```lua
----- Create a 2x2 red/blue checkerboard
---local data = {
---    255,0,0,255,   0,0,255,255,
---    0,0,255,255,   255,0,0,255,
---}
---local tex = pb.texture.create(2, 2, data)
---```
---@param width integer Texture width in pixels
---@param height integer Texture height in pixels
---@param data? integer[] Optional array of RGBA bytes (`width * height * 4` values, each `0`–`255`)
---@return PudimBasicsGl.Texture? texture The created texture, or `nil` on failure
---@return string? error Error message if creation failed
---@overload fun(self: PudimBasicsGl.texture, width: integer, height: integer, data?: integer[]): PudimBasicsGl.Texture?
function PudimBasicsGl.texture.create(width, height, data) end

---Flush pending texture draws to the GPU.
---
---Normally handled automatically by batch switching.
function PudimBasicsGl.texture.flush() end

---Create an empty, transparent texture you can draw into with
---`pb.renderer.set_target`. Like loaded images, row 0 is the top.
---@param width integer
---@param height integer
---@return PudimBasicsGl.Texture? texture
---@return string? error
function PudimBasicsGl.texture.create_target(width, height) end

--------------------------------------------------------------------------------
-- pb.time: Time/delta time module
--------------------------------------------------------------------------------

---Frame time, FPS and sleeping. Every function also accepts method-style
---calls (`pb.time:get()`).
---@class PudimBasicsGl.time
PudimBasicsGl.time = {}

---Get **total elapsed time** since the library was initialized.
---@return number time Time in seconds
function PudimBasicsGl.time.get() end

---Get the **delta time** (time elapsed since the last frame).
---
---### Example
---```lua
---local dt = pb.time.delta()
---player.x = player.x + speed * dt  -- frame-rate independent movement
---```
---@return number dt Delta time in seconds
function PudimBasicsGl.time.delta() end

---Update the time system. Call **once per frame** at the start of the loop.
---
---Must be called **before** `delta()` or `fps()` to get accurate values.
---
---### Example
---```lua
---while not pb.window.should_close(window) do
---    pb.time.update()
---    local dt = pb.time.delta()
---    -- ...
---end
---```
function PudimBasicsGl.time.update() end

---Get the current **frames per second**.
---
---Updates each frame based on `delta()`.
---@return number fps Current FPS
function PudimBasicsGl.time.fps() end

---Pause the whole program for `seconds`, without using the CPU.
---
---Works before any window exists (it uses the system's monotonic clock). For
---frame pacing prefer **VSync**: sleeping inside the loop delays input too.
---@param seconds number Duration to sleep in seconds
function PudimBasicsGl.time.sleep(seconds) end

--------------------------------------------------------------------------------
-- pb.input: Keyboard, mouse and gamepad input
--------------------------------------------------------------------------------

---Keyboard, mouse and gamepad input
---@class PudimBasicsGl.input
PudimBasicsGl.input = {}

-- Key constants (GLFW key codes)
---Space key
PudimBasicsGl.input.KEY_SPACE = 32
---Escape key
PudimBasicsGl.input.KEY_ESCAPE = 256
---Enter/Return key
PudimBasicsGl.input.KEY_ENTER = 257
---Tab key
PudimBasicsGl.input.KEY_TAB = 258
---Backspace key
PudimBasicsGl.input.KEY_BACKSPACE = 259
-- Arrow keys
---Up arrow
PudimBasicsGl.input.KEY_UP = 265
---Down arrow
PudimBasicsGl.input.KEY_DOWN = 264
---Left arrow
PudimBasicsGl.input.KEY_LEFT = 263
---Right arrow
PudimBasicsGl.input.KEY_RIGHT = 262
-- Letter keys (A-Z)
PudimBasicsGl.input.KEY_A = 65
PudimBasicsGl.input.KEY_B = 66
PudimBasicsGl.input.KEY_C = 67
PudimBasicsGl.input.KEY_D = 68
PudimBasicsGl.input.KEY_E = 69
PudimBasicsGl.input.KEY_F = 70
PudimBasicsGl.input.KEY_G = 71
PudimBasicsGl.input.KEY_H = 72
PudimBasicsGl.input.KEY_I = 73
PudimBasicsGl.input.KEY_J = 74
PudimBasicsGl.input.KEY_K = 75
PudimBasicsGl.input.KEY_L = 76
PudimBasicsGl.input.KEY_M = 77
PudimBasicsGl.input.KEY_N = 78
PudimBasicsGl.input.KEY_O = 79
PudimBasicsGl.input.KEY_P = 80
PudimBasicsGl.input.KEY_Q = 81
PudimBasicsGl.input.KEY_R = 82
PudimBasicsGl.input.KEY_S = 83
PudimBasicsGl.input.KEY_T = 84
PudimBasicsGl.input.KEY_U = 85
PudimBasicsGl.input.KEY_V = 86
PudimBasicsGl.input.KEY_W = 87
PudimBasicsGl.input.KEY_X = 88
PudimBasicsGl.input.KEY_Y = 89
PudimBasicsGl.input.KEY_Z = 90
-- Number keys (0-9)
PudimBasicsGl.input.KEY_0 = 48
PudimBasicsGl.input.KEY_1 = 49
PudimBasicsGl.input.KEY_2 = 50
PudimBasicsGl.input.KEY_3 = 51
PudimBasicsGl.input.KEY_4 = 52
PudimBasicsGl.input.KEY_5 = 53
PudimBasicsGl.input.KEY_6 = 54
PudimBasicsGl.input.KEY_7 = 55
PudimBasicsGl.input.KEY_8 = 56
PudimBasicsGl.input.KEY_9 = 57
-- Function keys (F1-F12)
PudimBasicsGl.input.KEY_F1 = 290
PudimBasicsGl.input.KEY_F2 = 291
PudimBasicsGl.input.KEY_F3 = 292
PudimBasicsGl.input.KEY_F4 = 293
PudimBasicsGl.input.KEY_F5 = 294
PudimBasicsGl.input.KEY_F6 = 295
PudimBasicsGl.input.KEY_F7 = 296
PudimBasicsGl.input.KEY_F8 = 297
PudimBasicsGl.input.KEY_F9 = 298
PudimBasicsGl.input.KEY_F10 = 299
PudimBasicsGl.input.KEY_F11 = 300
PudimBasicsGl.input.KEY_F12 = 301
-- Editing / navigation keys
PudimBasicsGl.input.KEY_DELETE = 261
PudimBasicsGl.input.KEY_INSERT = 260
PudimBasicsGl.input.KEY_HOME = 268
PudimBasicsGl.input.KEY_END = 269
PudimBasicsGl.input.KEY_PAGE_UP = 266
PudimBasicsGl.input.KEY_PAGE_DOWN = 267
---Keypad Enter
PudimBasicsGl.input.KEY_KP_ENTER = 335
---Left Windows/Command key
PudimBasicsGl.input.KEY_LEFT_SUPER = 343
---Right Windows/Command key
PudimBasicsGl.input.KEY_RIGHT_SUPER = 347
-- Modifier keys
---Left Shift
PudimBasicsGl.input.KEY_LEFT_SHIFT = 340
---Right Shift
PudimBasicsGl.input.KEY_RIGHT_SHIFT = 344
---Left Control
PudimBasicsGl.input.KEY_LEFT_CTRL = 341
---Right Control
PudimBasicsGl.input.KEY_RIGHT_CTRL = 345
---Left Alt
PudimBasicsGl.input.KEY_LEFT_ALT = 342
---Right Alt
PudimBasicsGl.input.KEY_RIGHT_ALT = 346
-- Mouse button constants
---Left mouse button
PudimBasicsGl.input.MOUSE_LEFT = 0
---Right mouse button
PudimBasicsGl.input.MOUSE_RIGHT = 1
---Middle mouse button
PudimBasicsGl.input.MOUSE_MIDDLE = 2
---Extra mouse button (back)
PudimBasicsGl.input.MOUSE_4 = 3
---Extra mouse button (forward)
PudimBasicsGl.input.MOUSE_5 = 4
-- Gamepad buttons (Xbox names; PlayStation aliases)
PudimBasicsGl.input.GAMEPAD_A = 0
PudimBasicsGl.input.GAMEPAD_B = 1
PudimBasicsGl.input.GAMEPAD_X = 2
PudimBasicsGl.input.GAMEPAD_Y = 3
PudimBasicsGl.input.GAMEPAD_CROSS = 0
PudimBasicsGl.input.GAMEPAD_CIRCLE = 1
PudimBasicsGl.input.GAMEPAD_SQUARE = 2
PudimBasicsGl.input.GAMEPAD_TRIANGLE = 3
PudimBasicsGl.input.GAMEPAD_LEFT_BUMPER = 4
PudimBasicsGl.input.GAMEPAD_RIGHT_BUMPER = 5
PudimBasicsGl.input.GAMEPAD_BACK = 6
PudimBasicsGl.input.GAMEPAD_START = 7
PudimBasicsGl.input.GAMEPAD_GUIDE = 8
PudimBasicsGl.input.GAMEPAD_LEFT_THUMB = 9
PudimBasicsGl.input.GAMEPAD_RIGHT_THUMB = 10
PudimBasicsGl.input.GAMEPAD_DPAD_UP = 11
PudimBasicsGl.input.GAMEPAD_DPAD_RIGHT = 12
PudimBasicsGl.input.GAMEPAD_DPAD_DOWN = 13
PudimBasicsGl.input.GAMEPAD_DPAD_LEFT = 14
-- Gamepad axes (sticks -1..1, triggers -1 released .. 1 fully pressed)
PudimBasicsGl.input.GAMEPAD_AXIS_LEFT_X = 0
PudimBasicsGl.input.GAMEPAD_AXIS_LEFT_Y = 1
PudimBasicsGl.input.GAMEPAD_AXIS_RIGHT_X = 2
PudimBasicsGl.input.GAMEPAD_AXIS_RIGHT_Y = 3
PudimBasicsGl.input.GAMEPAD_AXIS_LEFT_TRIGGER = 4
PudimBasicsGl.input.GAMEPAD_AXIS_RIGHT_TRIGGER = 5

---Check if a key is **currently held down**.
---
---### Example
---```lua
---if pb.input.is_key_pressed(pb.input.KEY_W) then
---    player.y = player.y - speed * dt
---end
---```
---@param key integer Key constant (e.g. `pb.input.KEY_SPACE`)
---@return boolean pressed `true` if the key is held down
function PudimBasicsGl.input.is_key_pressed(key) end

---Check if a key is **not** pressed (released).
---@param key integer Key constant (e.g. `pb.input.KEY_W`)
---@return boolean released `true` if the key is not held down
function PudimBasicsGl.input.is_key_released(key) end

---Check if a mouse button is **currently held down**.
---
---### Example
---```lua
---if pb.input.is_mouse_button_pressed(pb.input.MOUSE_LEFT) then
---    -- shoot!
---end
---```
---@param button integer Mouse button constant (e.g. `pb.input.MOUSE_LEFT`)
---@return boolean pressed `true` if the button is held down
function PudimBasicsGl.input.is_mouse_button_pressed(button) end

---Get the **mouse cursor position** relative to the window.
---
---### Example
---```lua
---local mx, my = pb.input.get_mouse_position()
---```
---@return number x Cursor X position in pixels
---@return number y Cursor Y position in pixels
function PudimBasicsGl.input.get_mouse_position() end

---Set the mouse cursor position within the window.
---@param x number X position in pixels
---@param y number Y position in pixels
function PudimBasicsGl.input.set_mouse_position(x, y) end

---Show or hide the mouse cursor.
---@param visible boolean `true` to show the cursor, `false` to hide it
function PudimBasicsGl.input.set_cursor_visible(visible) end

---Lock or unlock the mouse cursor (for **FPS-style** camera control).
---
---When locked, the cursor is hidden and mouse movement reports raw deltas.
---@param locked boolean `true` to lock (disable) the cursor, `false` to unlock
function PudimBasicsGl.input.set_cursor_locked(locked) end

---`true` only in the frame the key went down (menus, jumping, toggles).
---
---### Example
---```lua
---if pb.input.is_key_just_pressed(pb.input.KEY_SPACE) then player:jump() end
---```
---@param key integer
---@return boolean
function PudimBasicsGl.input.is_key_just_pressed(key) end

---`true` only in the frame the key went up.
---@param key integer
---@return boolean
function PudimBasicsGl.input.is_key_just_released(key) end

---`true` when the key went down **or** the OS repeated it this frame (holding
---a key in a text field / menu navigation).
---@param key integer
---@return boolean
function PudimBasicsGl.input.is_key_repeated(key) end

---`true` only in the frame the mouse button went down.
---@param button integer
---@return boolean
function PudimBasicsGl.input.is_mouse_button_just_pressed(button) end

---`true` only in the frame the mouse button went up.
---@param button integer
---@return boolean
function PudimBasicsGl.input.is_mouse_button_just_released(button) end

---Mouse wheel / touchpad movement this frame (`dy > 0` = scrolled up).
---@return number dx
---@return number dy
function PudimBasicsGl.input.get_scroll() end

---Text typed this frame, as UTF-8 (`""` if none). Respects the keyboard
---layout, dead keys and IME, unlike key codes.
---@return string text
function PudimBasicsGl.input.get_text() end

---Simulate a key event on the current window (tests, replays, virtual
---controls). `down` may also be `"press"`, `"release"` or `"repeat"`.
---@param key integer
---@param down boolean|"press"|"release"|"repeat"
function PudimBasicsGl.input.inject_key(key, down) end

---Simulate a mouse button event.
---@param button integer
---@param down boolean|"press"|"release"
function PudimBasicsGl.input.inject_mouse_button(button, down) end

---Simulate the mouse moving to (x, y) in window coordinates (until the real
---mouse moves).
---@param x number
---@param y number
function PudimBasicsGl.input.inject_mouse_position(x, y) end

---Simulate wheel movement.
---@param dx number
---@param dy? number
function PudimBasicsGl.input.inject_scroll(dx, dy) end

---Simulate typed text (UTF-8).
---@param text string
function PudimBasicsGl.input.inject_text(text) end

---Ids of the connected gamepads (joysticks with a known mapping).
---@return integer[] ids
function PudimBasicsGl.input.get_gamepads() end

---Check if a gamepad is connected
---@param id? integer Gamepad id (default 1)
---@return boolean
function PudimBasicsGl.input.is_gamepad_connected(id) end

---Gamepad name, or `nil`
---@param id? integer
---@return string? name
function PudimBasicsGl.input.get_gamepad_name(id) end

---Axis value: sticks `-1..1` (y down is positive), triggers `-1..1`.
---Returns `0` when the gamepad is not connected.
---
---### Example
---```lua
---local x = pb.input.get_gamepad_axis(1, pb.input.GAMEPAD_AXIS_LEFT_X)
---if math.abs(x) > 0.2 then player.x = player.x + x * speed * dt end
---```
---@param id integer
---@param axis integer `GAMEPAD_AXIS_*`
---@return number
function PudimBasicsGl.input.get_gamepad_axis(id, axis) end

---Gamepad buttons
---@param id integer
---@param button integer `GAMEPAD_*`
---@return boolean
function PudimBasicsGl.input.is_gamepad_button_pressed(id, button) end

---`true` only in the frame the button went down.
---@param id integer
---@param button integer
---@return boolean
function PudimBasicsGl.input.is_gamepad_button_just_pressed(id, button) end

---`true` only in the frame the button went up.
---@param id integer
---@param button integer
---@return boolean
function PudimBasicsGl.input.is_gamepad_button_just_released(id, button) end

--------------------------------------------------------------------------------
-- pb.audio: Audio loading and playback module
--------------------------------------------------------------------------------

---A loaded sound or music (userdata), made with `pb.audio.load()`.
---
---Freed by the **garbage collector** or by `destroy()`. `tostring(sound)`
---shows its length and whether it is playing.
---
---### Example
---```lua
---local sfx = pb.audio.load("jump.wav")
---sfx:play()
---sfx:set_volume(0.5)
---```
---@class PudimBasicsGl.Sound
local Sound = {}

---Play the sound from the beginning
function Sound:play() end

---Stop playback and rewind to start
function Sound:stop() end

---Pause playback at the current position
function Sound:pause() end

---Resume playback from where it was paused
function Sound:resume() end

---Check if the sound is currently playing
---@return boolean
function Sound:is_playing() end

---Enable or disable looping
---@param loop boolean
function Sound:set_looping(loop) end

---Check if looping is enabled
---@return boolean
function Sound:is_looping() end

---Set volume (`0.0` = silent, `1.0` = normal, `>1.0` = amplified)
---@param volume number
function Sound:set_volume(volume) end

---Get current volume
---@return number
function Sound:get_volume() end

---Set pitch/speed (`1.0` = normal, `0.5` = half, `2.0` = double)
---@param pitch number
function Sound:set_pitch(pitch) end

---Get current pitch
---@return number
function Sound:get_pitch() end

---Stereo position: `-1` left, `0` center, `1` right
---@param pan number
function Sound:set_pan(pan) end

---Current stereo position
---@return number
function Sound:get_pan() end

---Length in seconds (`0` if unknown)
---@return number
function Sound:get_duration() end

---Playback position in seconds
---@return number
function Sound:get_position() end

---Jump to a position
---@param seconds number
---@return boolean
function Sound:seek(seconds) end

---`true` if loaded with `{ stream = true }`
---@return boolean
function Sound:is_streamed() end

---Destroy the sound and free resources
function Sound:destroy() end

---A mixing group (e.g. music, sfx) made with `pb.audio.new_group()`: its volume
---and pause apply to every sound loaded with `{ group = group }`.
---`tostring(group)` shows its volume and how many sounds use it.
---@class PudimBasicsGl.SoundGroup
local SoundGroup = {}

---Set the volume of every sound in the group (multiplies each sound's own volume).
---@param volume number `0` silent, `1` normal
function SoundGroup:set_volume(volume) end

---The group volume.
---@return number volume
function SoundGroup:get_volume() end

---Pause every sound in the group (e.g. the game sounds while a menu is open).
function SoundGroup:pause() end

---Resume the sounds paused by `pause()`.
function SoundGroup:resume() end

---`true` between `pause()` and `resume()`.
---@return boolean
function SoundGroup:is_paused() end

---Free the group. Fails while sounds still use it: destroy those first.
---@return true|nil ok
---@return string? error
function SoundGroup:destroy() end

---@class (exact) PudimBasicsGl.AudioLoadOptions
---@field stream? boolean Decode from disk while playing (long music) instead of loading it all
---@field group? PudimBasicsGl.SoundGroup Route the sound through this group

---Audio loading and playback module
---@class PudimBasicsGl.audio
PudimBasicsGl.audio = {}

---Load an audio file (**WAV**, **MP3**, **FLAC**).
---
---Returns `nil, error_string` on failure (does **not** throw).
---
---### Example
---```lua
---local music, err = pb.audio.load("background.mp3")
---if music then
---    music:set_looping(true)
---    music:play()
---end
---```
---@param filepath string Path to the audio file
---@param options? PudimBasicsGl.AudioLoadOptions `{ stream = true, group = music_group }`
---@return PudimBasicsGl.Sound? sound The loaded sound, or `nil` on failure
---@return string? error Error message if loading failed
---@overload fun(self: PudimBasicsGl.audio, filepath: string, options?: PudimBasicsGl.AudioLoadOptions): PudimBasicsGl.Sound?, string?
function PudimBasicsGl.audio.load(filepath, options) end

---Create a mixing group with its own volume and pause/resume.
---
---### Example
---```lua
---local music = pb.audio.new_group()
---local song = pb.audio.load("theme.mp3", { stream = true, group = music })
---music:set_volume(0.4)
---```
---@return PudimBasicsGl.SoundGroup? group
---@return string? error
function PudimBasicsGl.audio.new_group() end

---Set the **master volume** (affects all sounds globally).
---
---### Example
---```lua
---pb.audio.set_master_volume(0.3)  -- 30% volume
---```
---@param volume number Master volume (`0.0` = silent, `1.0` = normal, `>1.0` = amplified)
function PudimBasicsGl.audio.set_master_volume(volume) end

---Get the current **master volume**.
---@return number volume Current master volume
function PudimBasicsGl.audio.get_master_volume() end

---Shut down the audio engine and release **all** audio resources.
---
---Live sounds and groups become inert; the engine starts again on the next
---`load`.
function PudimBasicsGl.audio.shutdown() end

--------------------------------------------------------------------------------
-- pb.text: Text rendering and font module
--------------------------------------------------------------------------------

---Opaque font handle (userdata). Loaded via `pb.text.load()`.
---
---Automatically freed by **garbage collection**, or manually via `:destroy()`.
---
---### Example
---```lua
---local font = pb.text.load("fonts/NotoSans.ttf", 24)
---font:draw("Hello!", 10, 10, 1.0, 1.0, 1.0, 1.0)
---local w, h = font:measure("Hello!")
---```
---@class PudimBasicsGl.Font
local Font = {}

---Draw text at position with color
---@param text string
---@param x number
---@param y number
---@param r number|PudimBasicsGl.Color
---@param g? number
---@param b? number
---@param a? number
function Font:draw(text, x, y, r, g, b, a) end

---Measure text width and height without drawing
---@param text string
---@return number
---@return number
function Font:measure(text) end

---Change font size (re-rasterizes the glyph atlas)
---@param size number
function Font:set_size(size) end

---Get current font size in pixels
---@return number
function Font:get_size() end

---Get line height in pixels
---@return number
function Font:get_line_height() end

---Destroy font and free resources
function Font:destroy() end

---Text rendering and font module
---@class PudimBasicsGl.text
PudimBasicsGl.text = {}

---Load a **TrueType** font file (`.ttf`) at a given pixel size.
---
---Returns `nil, error_string` on failure (does **not** throw).
---
---### Example
---```lua
---local font = pb.text.load("/usr/share/fonts/noto/NotoSans-Regular.ttf", 20)
---```
---@param filepath string Path to the `.ttf` font file
---@param size? number Font size in pixels (default: `24`)
---@return PudimBasicsGl.Font? font The loaded font, or `nil` on failure
---@return string? error Error message if loading failed
---@overload fun(self: PudimBasicsGl.text, filepath: string, size?: number): PudimBasicsGl.Font?, string?
function PudimBasicsGl.text.load(filepath, size) end

---Flush pending text draws to the GPU.
---
---Normally handled automatically by batch switching.
function PudimBasicsGl.text.flush() end

--------------------------------------------------------------------------------
-- pb.camera: 2D camera module
--------------------------------------------------------------------------------

---2D camera module
---@class PudimBasicsGl.camera
PudimBasicsGl.camera = {}

---Set the **camera position** (world offset).
---
---At `(0, 0)` the view is identical to no camera.
---
---### Example
---```lua
---pb.camera.set_position(player.x - W/2, player.y - H/2)
---```
---@param x number X position in world space
---@param y number Y position in world space
function PudimBasicsGl.camera.set_position(x, y) end

---Get the current camera position.
---@return number x X position
---@return number y Y position
function PudimBasicsGl.camera.get_position() end

---Move the camera by a **delta** offset.
---
---### Example
---```lua
---pb.camera.move(dx * dt, dy * dt)  -- smooth following
---```
---@param dx number Delta X
---@param dy number Delta Y
function PudimBasicsGl.camera.move(dx, dy) end

---Set camera **zoom** level.
---
---Values `> 1.0` zoom in, `< 1.0` zoom out. Zoom is applied around
---the screen center.
---
---### Example
---```lua
---pb.camera.set_zoom(2.0)  -- 2x zoom in
---```
---@param zoom number Zoom level (must be `> 0`)
function PudimBasicsGl.camera.set_zoom(zoom) end

---Get the current camera zoom level.
---@return number zoom Current zoom level
function PudimBasicsGl.camera.get_zoom() end

---Set camera **rotation** in degrees.
---
---Rotation is applied around the screen center.
---@param angle number Rotation angle in degrees
function PudimBasicsGl.camera.set_rotation(angle) end

---Get camera rotation in degrees.
---@return number angle Current rotation angle
function PudimBasicsGl.camera.get_rotation() end

---Center the camera on a **world point**.
---
---Sets the position so that `(x, y)` appears at screen center.
---
---### Example
---```lua
---pb.camera.look_at(player.x, player.y, W, H)
---```
---@param x number World X to center on
---@param y number World Y to center on
---@param screen_width integer Screen width in pixels
---@param screen_height integer Screen height in pixels
function PudimBasicsGl.camera.look_at(x, y, screen_width, screen_height) end

---**Reset** camera to defaults: `position=(0,0)`, `zoom=1`, `rotation=0`.
function PudimBasicsGl.camera.reset() end

---Convert **screen** coordinates to **world** coordinates.
---
---Uses the last screen size from `renderer.begin()`.
---
---### Example
---```lua
---local mx, my = pb.input.get_mouse_position()
---local wx, wy = pb.camera.screen_to_world(mx, my)
---```
---@param sx number Screen X coordinate
---@param sy number Screen Y coordinate
---@return number wx World X coordinate
---@return number wy World Y coordinate
function PudimBasicsGl.camera.screen_to_world(sx, sy) end

---Convert **world** coordinates to **screen** coordinates.
---
---Uses the last screen size from `renderer.begin()`.
---@param wx number World X coordinate
---@param wy number World Y coordinate
---@return number sx Screen X coordinate
---@return number sy Screen Y coordinate
function PudimBasicsGl.camera.world_to_screen(wx, wy) end

--------------------------------------------------------------------------------
-- pb.shader: Custom shader module
--------------------------------------------------------------------------------

---Opaque shader program handle (userdata).
---
---### Example
---```lua
---local shader = pb.shader.create(vert_src, frag_src)
---shader:use()
---shader:set_float("u_time", pb.time.get())
---shader:unuse()
---```
---@class PudimBasicsGl.Shader
local Shader = {}

---Draw primitives and textures with this shader until `unuse()` (flushes pending batches). Primitives: `0: vec2 aPos`, `1: vec4 aColor`; textures: `0: vec2 aPos`, `1: vec2 aTexCoord`, `2: vec4 aColor`. `projection`, `pointSize` and `textureSampler` uniforms are filled in when declared.
function Shader:use() end

---Return to the built-in shaders (flushes pending batches)
function Shader:unuse() end

---Set an `int` uniform
---@param name string
---@param value integer
function Shader:set_int(name, value) end

---Set a `float` uniform
---@param name string
---@param value number
function Shader:set_float(name, value) end

---Set a `vec2` uniform
---@param name string
---@param x number
---@param y number
function Shader:set_vec2(name, x, y) end

---Set a `vec3` uniform
---@param name string
---@param x number
---@param y number
---@param z number
function Shader:set_vec3(name, x, y, z) end

---Set a `vec4` uniform
---@param name string
---@param x number
---@param y number
---@param z number
---@param w number
function Shader:set_vec4(name, x, y, z, w) end

---Set a `mat4` uniform (16 floats, column-major)
---@param name string
---@param matrix number[]
function Shader:set_mat4(name, matrix) end

---Get the OpenGL program ID
---@return integer
function Shader:get_id() end

---`false` after destroy() or once every window it could be used in is gone
---@return boolean
function Shader:is_valid() end

---Rebuild a shader made with `shader.load` from its files. On a compile error the old program stays in use
---@return true|nil
---@return string?
function Shader:reload() end

---`true` if its files changed and it was rebuilt, `false` if unchanged, `nil, err` if the edit does not compile (reported once per change)
---@return boolean|nil
---@return string?
function Shader:reload_if_changed() end

---Destroy the shader and free GPU resources
function Shader:destroy() end

---Custom shader module
---@class PudimBasicsGl.shader
PudimBasicsGl.shader = {}

---Create a shader program from **GLSL source strings**.
---
---Returns `nil, error_string` on compilation or linking failure; the error
---includes the GLSL compiler/linker log (e.g.
---`"fragment shader compilation failed: 0:3(1): error: ..."`).
---Requires a window (OpenGL context).
---
---### Example
---```lua
---local shader, err = pb.shader.create(vertex_src, fragment_src)
---if not shader then print("Shader error: " .. err) end
---```
---@param vertex_src string GLSL vertex shader source code
---@param fragment_src string GLSL fragment shader source code
---@return PudimBasicsGl.Shader? shader The compiled shader program, or `nil` on failure
---@return string? error Error message if compilation/linking failed
function PudimBasicsGl.shader.create(vertex_src, fragment_src) end

---Load a shader program from **files** on disk.
---
---### Example
---```lua
---local shader = pb.shader.load("shaders/vert.glsl", "shaders/frag.glsl")
---```
---@param vertex_path string Path to the vertex shader file
---@param fragment_path string Path to the fragment shader file
---@return PudimBasicsGl.Shader? shader The compiled shader program, or `nil` on failure
---@return string? error Error message if loading/compilation failed
function PudimBasicsGl.shader.load(vertex_path, fragment_path) end

---Deactivate the custom shader and return to the **built-in shaders**
---(pending batches are drawn with the custom shader first).
function PudimBasicsGl.shader.unuse() end

--------------------------------------------------------------------------------
-- pb.math: Vectors, matrices and utility functions
--------------------------------------------------------------------------------

---A vector, a plain list of numbers or a table with `x`, `y` (and `z`, `w`).
---@alias PudimBasicsGl.VecLike PudimBasicsGl.Vec|number[]|{x: number, y: number, z?: number, w?: number}

---A number, a vector or a matrix.
---@alias PudimBasicsGl.MathValue number|PudimBasicsGl.Vec|PudimBasicsGl.Mat

---A vector of N components: a Lua list `{c1, ..., cN}` with a metatable.
---`v.x`, `v.y`, `v.z`, `v.w` are components 1 to 4; `#v` is the size.
---
---### Example
---```lua
---local v = pb.math.vec(1, 2, 3)
---print(v.x, v[3], #v)          -- 1.0  3.0  3
---local w = (v + pb.math.vec(1, 1, 1)) * 2
---print(w)                      -- Vec(4, 6, 8)
---```
---@class PudimBasicsGl.Vec
---@field [integer] number Component i
---@field x number Component 1
---@field y number Component 2
---@field z number Component 3 (nil if the vector has fewer)
---@field w number Component 4 (nil if the vector has fewer)
---@operator add(PudimBasicsGl.Vec|number): PudimBasicsGl.Vec
---@operator sub(PudimBasicsGl.Vec|number): PudimBasicsGl.Vec
---@operator mul(PudimBasicsGl.Mat): PudimBasicsGl.Vec
---@operator mul(PudimBasicsGl.Vec|number): PudimBasicsGl.Vec
---@operator div(PudimBasicsGl.Vec|number): PudimBasicsGl.Vec
---@operator unm: PudimBasicsGl.Vec
local Vec = {}

---Same as `pb.math.dot(v, other)`.
---@param other PudimBasicsGl.VecLike Vector of the same size
---@return number result Dot product
function Vec:dot(other) end

---Same as `pb.math.cross(v, other)`.
---@param other PudimBasicsGl.VecLike Vector of the same size
---@return PudimBasicsGl.Vec|number result 3D: a vector; 2D: the z of the 3D product
function Vec:cross(other) end

---Same as `pb.math.length(v)`.
---@return number length Vector length
function Vec:length() end

---Same as `pb.math.normalize(v)`.
---@return PudimBasicsGl.Vec result Normalized vector
function Vec:normalize() end

---Same as `pb.math.distance(v, other)`.
---@param other PudimBasicsGl.VecLike Vector of the same size
---@return number distance Length of `v - other`
function Vec:distance(other) end

---Same as `pb.math.lerp(v, other, t)`.
---@param other PudimBasicsGl.VecLike Target vector
---@param t number Interpolation factor
---@return PudimBasicsGl.Vec result Interpolated vector
function Vec:lerp(other, t) end

---Return every component, in order.
---
---### Example
---```lua
---shader:set_vec3("uColor", color:unpack())
---```
---@return number ... The components
function Vec:unpack() end

---A matrix of `rows` x `cols`: **one flat Lua list** of `rows * cols` numbers in
---row-major order (element `(i, j)` is `m[(i - 1) * m.cols + j]`), plus the
---fields `rows` and `cols`.
---
---`shader:set_mat4` expects column-major order: pass `m:transpose()`.
---
---### Example
---```lua
---local A = pb.math.mat(2, 3, 1, 2, 3,
---                            4, 5, 6)
---print(A[4], A:get(2, 1))      -- 4.0  4.0
---print(A * pb.math.vec(1, 1, 1)) -- Vec(6, 15)
---```
---@class PudimBasicsGl.Mat
---@field [integer] number Element i of the flat list (row-major)
---@field rows integer Number of rows
---@field cols integer Number of columns
---@operator add(PudimBasicsGl.Mat|number): PudimBasicsGl.Mat
---@operator sub(PudimBasicsGl.Mat|number): PudimBasicsGl.Mat
---@operator mul(PudimBasicsGl.Vec): PudimBasicsGl.Vec
---@operator mul(PudimBasicsGl.Mat|number): PudimBasicsGl.Mat
---@operator div(number): PudimBasicsGl.Mat
---@operator unm: PudimBasicsGl.Mat
local Mat = {}

---Element at row `i`, column `j` (1-based).
---@param i integer Row
---@param j integer Column
---@return number value The element
function Mat:get(i, j) end

---Set the element at row `i`, column `j` (1-based). Returns the matrix itself.
---@param i integer Row
---@param j integer Column
---@param value number New value
---@return PudimBasicsGl.Mat m The same matrix
function Mat:set(i, j, value) end

---Row `i` as a new vector of `cols` components.
---@param i integer Row
---@return PudimBasicsGl.Vec row The row
function Mat:row(i) end

---Column `j` as a new vector of `rows` components.
---@param j integer Column
---@return PudimBasicsGl.Vec col The column
function Mat:col(j) end

---Same as `pb.math.transpose(m)`.
---@return PudimBasicsGl.Mat result `cols` x `rows` matrix
function Mat:transpose() end

---Same as `pb.math.determinant(m)`.
---@return number det The determinant
function Mat:determinant() end

---Same as `pb.math.inverse(m)`.
---@return PudimBasicsGl.Mat? result The inverse, or `nil` if the matrix is singular
---@return string? error `"matrix is singular"`
function Mat:inverse() end

---Return every element of the flat list, in row-major order.
---@return number ... The elements
function Mat:unpack() end

---Vectors of any size (`vec`) and matrices of any size (`mat`), with the `+ - * /`
---operators between matrices, vectors and numbers.
---
---- A **vector** is a Lua list `{c1, c2, ..., cN}`; `v.x`, `v.y`, `v.z`, `v.w`
---  read and write components 1 to 4, and `#v` is its size.
---- A **matrix** is **one flat list** of `rows * cols` numbers in row-major order
---  (element `(i, j)` is `m[(i - 1) * m.cols + j]`), with the fields `rows` and `cols`.
---
---| Expression | Result |
---|---|---|
---| `a + b`, `a - b` | element by element (same size), or every element with a number |
---| `vec * vec`, `vec / vec` | element by element |
---| `mat * mat` | matrix product (`a.cols == b.rows`) |
---| `mat * vec` | the vector as a column: vector of `mat.rows` components |
---| `vec * mat` | the vector as a row: vector of `mat.cols` components |
---| `x * n`, `n * x`, `x / n` | every element times / divided by the number |
---| `-x` | every element negated |
---| `a == b` | same kind, same size, same elements |
---
---The functions `add`, `sub`, `mul` and `div` do the same as the operators and
---also accept plain lists (`{1, 2}`) and `{x=, y=}` tables as vectors.
---@class PudimBasicsGl.math
PudimBasicsGl.math = {}

---π
PudimBasicsGl.math.PI = 3.1415926535897931
---2π, a full turn in radians
PudimBasicsGl.math.TAU = 6.2831853071795862
---π/2, a quarter turn
PudimBasicsGl.math.HALF_PI = 1.5707963267948966

---**Linear interpolation** between two values: `a + (b - a) * t`.
---
---Works with numbers, vectors and matrices (`a` and `b` of the same size).
---
---### Example
---```lua
---local mid = pb.math.lerp(0, 100, 0.5)  -- 50
---local p = pb.math.lerp(pb.math.vec(0, 0), pb.math.vec(10, 20), 0.5)  -- Vec(5, 10)
---```
---@param a PudimBasicsGl.MathValue|PudimBasicsGl.VecLike Start value
---@param b PudimBasicsGl.MathValue|PudimBasicsGl.VecLike End value
---@param t number Interpolation factor (`0.0` = a, `1.0` = b)
---@return PudimBasicsGl.MathValue result Interpolated value
function PudimBasicsGl.math.lerp(a, b, t) end

---**Clamp** a value between `min` and `max`.
---
---### Example
---```lua
---local hp = pb.math.clamp(hp - damage, 0, max_hp)
---```
---@param value number Value to clamp
---@param min number Minimum bound
---@param max number Maximum bound
---@return number result Clamped value
function PudimBasicsGl.math.clamp(value, min, max) end

---Convert **degrees** to **radians**.
---@param degrees number Angle in degrees
---@return number radians Angle in radians
function PudimBasicsGl.math.radians(degrees) end

---Convert **radians** to **degrees**.
---@param radians number Angle in radians
---@return number degrees Angle in degrees
function PudimBasicsGl.math.degrees(radians) end

---Create a **vector** of any size: one component per argument, or a copy of a
---list (`{1, 2, 3}`), of another vector or of a `{x=, y=, z=, w=}` table.
---
---### Example
---```lua
---local pos = pb.math.vec(100, 200)       -- 2D
---local color = pb.math.vec(1, 0.5, 0, 1) -- 4D
---local big = pb.math.vec({1, 2, 3, 4, 5, 6})
---print(pos.x, pos.y, #big)
---```
---@param ... number The components (at least one)
---@return PudimBasicsGl.Vec vec The vector
---@overload fun(list: PudimBasicsGl.VecLike): PudimBasicsGl.Vec
function PudimBasicsGl.math.vec(...) end

---Create a **matrix** of `rows` x `cols`. The values come in row-major order,
---either as numbers after `cols` or as one flat list; without values the matrix
---is filled with zeros. The matrix is a single flat list, not a list of lists.
---
---### Example
---```lua
---local A = pb.math.mat(2, 2, 1, 2,
---                            3, 4)
---local B = pb.math.mat(2, 3, {1, 2, 3, 4, 5, 6})
---local Z = pb.math.mat(3, 3)             -- zeros
---print(A * B)                            -- Mat2x3(9, 12, 15; 19, 26, 33)
---```
---@param rows integer Number of rows
---@param cols integer Number of columns
---@param ... number `rows * cols` values, row by row (optional: zeros)
---@return PudimBasicsGl.Mat mat The matrix
---@overload fun(rows: integer, cols: integer, values: number[]): PudimBasicsGl.Mat
function PudimBasicsGl.math.mat(rows, cols, ...) end

---Create the **identity matrix** of `n` x `n`.
---@param n integer Size
---@return PudimBasicsGl.Mat mat The identity matrix
function PudimBasicsGl.math.identity(n) end

---**Add** element by element: two vectors (same size), two matrices (same size),
---or a vector/matrix and a number (added to every element). Same as `a + b`.
---
---### Example
---```lua
---local v = pb.math.add({1, 2}, {3, 4})  -- Vec(4, 6)
---```
---@param a PudimBasicsGl.MathValue|PudimBasicsGl.VecLike First operand
---@param b PudimBasicsGl.MathValue|PudimBasicsGl.VecLike Second operand
---@return PudimBasicsGl.MathValue result Sum
function PudimBasicsGl.math.add(a, b) end

---**Subtract** element by element, with the same rules as `add`. Same as `a - b`.
---@param a PudimBasicsGl.MathValue|PudimBasicsGl.VecLike First operand
---@param b PudimBasicsGl.MathValue|PudimBasicsGl.VecLike Second operand
---@return PudimBasicsGl.MathValue result Difference
function PudimBasicsGl.math.sub(a, b) end

---**Multiply**. Same as `a * b`:
---
---- matrix x matrix: matrix product (`a.cols == b.rows`)
---- matrix x vector: the vector is a column; returns a vector of `a.rows` components
---- vector x matrix: the vector is a row; returns a vector of `b.cols` components
---- with a number: every element times the number
---- vector x vector: element by element
---
---### Example
---```lua
---local R = pb.math.mat(2, 2, 0, -1,
---                            1,  0)        -- 90° rotation
---local p = R * pb.math.vec(1, 0)          -- Vec(0, 1)
---local doubled = pb.math.mul(velocity, 2)
---```
---@param a PudimBasicsGl.MathValue|PudimBasicsGl.VecLike First operand
---@param b PudimBasicsGl.MathValue|PudimBasicsGl.VecLike Second operand
---@return PudimBasicsGl.MathValue result Product
function PudimBasicsGl.math.mul(a, b) end

---**Divide** element by element, with the same rules as `add`. Same as `a / b`.
---To "divide" by a matrix, multiply by its `inverse`.
---@param a PudimBasicsGl.MathValue|PudimBasicsGl.VecLike First operand
---@param b PudimBasicsGl.MathValue|PudimBasicsGl.VecLike Second operand
---@return PudimBasicsGl.MathValue result Quotient
function PudimBasicsGl.math.div(a, b) end

---Compute the **dot product** of two vectors of the same size.
---@param a PudimBasicsGl.VecLike First vector
---@param b PudimBasicsGl.VecLike Second vector
---@return number result Dot product
function PudimBasicsGl.math.dot(a, b) end

---**Cross product**. For 3D vectors returns a vector; for 2D vectors returns the
---`z` of the 3D product (`a.x * b.y - a.y * b.x`), handy to know which side a
---point is on.
---@param a PudimBasicsGl.VecLike First vector
---@param b PudimBasicsGl.VecLike Second vector
---@return PudimBasicsGl.Vec|number result Cross product
function PudimBasicsGl.math.cross(a, b) end

---Get the **length** (Euclidean norm) of a vector.
---@param v PudimBasicsGl.VecLike Vector
---@return number length Vector length
function PudimBasicsGl.math.length(v) end

---**Normalize** a vector (make it unit length).
---
---Returns a zero vector if the input length is `~0`.
---@param v PudimBasicsGl.VecLike Vector to normalize
---@return PudimBasicsGl.Vec result Normalized vector
function PudimBasicsGl.math.normalize(v) end

---**Distance** between two vectors of the same size (`length(a - b)`).
---@param a PudimBasicsGl.VecLike First point
---@param b PudimBasicsGl.VecLike Second point
---@return number distance Distance
function PudimBasicsGl.math.distance(a, b) end

---**Transpose** a matrix: `rows` x `cols` becomes `cols` x `rows`.
---@param m PudimBasicsGl.Mat Matrix
---@return PudimBasicsGl.Mat result Transposed matrix
function PudimBasicsGl.math.transpose(m) end

---**Determinant** of a square matrix of any size.
---@param m PudimBasicsGl.Mat Square matrix
---@return number det The determinant
function PudimBasicsGl.math.determinant(m) end

---**Inverse** of a square matrix of any size. Returns `nil, "matrix is singular"` when there is none.
---
---### Example
---```lua
---local inv, err = pb.math.inverse(M)
---if inv then print(M * inv) end  -- identity
---```
---@param m PudimBasicsGl.Mat Square matrix
---@return PudimBasicsGl.Mat? result The inverse
---@return string? error Error message if the matrix is singular
function PudimBasicsGl.math.inverse(m) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y)`.
---@deprecated Use `pb.math.vec(x, y)`.
---@param x? number X component (default `0`)
---@param y? number Y component (default `0`)
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec2(x, y) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y, z)`.
---@deprecated Use `pb.math.vec(x, y, z)`.
---@param x? number X component (default `0`)
---@param y? number Y component (default `0`)
---@param z? number Z component (default `0`)
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec3(x, y, z) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y, z, w)`.
---@deprecated Use `pb.math.vec(x, y, z, w)`.
---@param x? number X component (default `0`)
---@param y? number Y component (default `0`)
---@param z? number Z component (default `0`)
---@param w? number W component (default `0`)
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec4(x, y, z, w) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `a + b` or `pb.math.add(a, b)`.
---@deprecated Use `a + b` or `pb.math.add(a, b)`.
---@param v1 PudimBasicsGl.VecLike First vector
---@param v2 PudimBasicsGl.VecLike Second vector
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec_add(v1, v2) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `a - b` or `pb.math.sub(a, b)`.
---@deprecated Use `a - b` or `pb.math.sub(a, b)`.
---@param v1 PudimBasicsGl.VecLike First vector
---@param v2 PudimBasicsGl.VecLike Second vector
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec_sub(v1, v2) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `v * scalar` or `pb.math.mul(v, scalar)`.
---@deprecated Use `v * scalar` or `pb.math.mul(v, scalar)`.
---@param v PudimBasicsGl.VecLike Vector
---@param scalar number Scale factor
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec_scale(v, scalar) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.length(v)` or `v:length()`.
---@deprecated Use `pb.math.length(v)` or `v:length()`.
---@param v PudimBasicsGl.VecLike Vector
---@return number result
function PudimBasicsGl.math.vec_length(v) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.normalize(v)` or `v:normalize()`.
---@deprecated Use `pb.math.normalize(v)` or `v:normalize()`.
---@param v PudimBasicsGl.VecLike Vector
---@return PudimBasicsGl.Vec result
function PudimBasicsGl.math.vec_normalize(v) end

---Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.dot(a, b)` or `a:dot(b)`.
---@deprecated Use `pb.math.dot(a, b)` or `a:dot(b)`.
---@param v1 PudimBasicsGl.VecLike First vector
---@param v2 PudimBasicsGl.VecLike Second vector
---@return number result
function PudimBasicsGl.math.vec_dot(v1, v2) end

--------------------------------------------------------------------------------
-- pb.studio: Tools for building editors, studios, and exporters
--------------------------------------------------------------------------------

---Tracks files for changes (hot reload). Made with `pb.studio.watch`.
---@class PudimBasicsGl.Watcher
local Watcher = {}

---Files added, changed or removed since the last poll (empty when nothing changed)
---@return string[]
function Watcher:poll() end

---Watch one more file or directory
---@param path string
function Watcher:add(path) end

---Tools for building editors, studios, and exporters
---@class PudimBasicsGl.studio
PudimBasicsGl.studio = {}

---List all files and folders in a **directory**.
---
---Directory entries are returned with a trailing `"/"`.
---
---### Example
---```lua
---local files, err = pb.studio.list_dir(".")
---if files then
---    for _, name in ipairs(files) do print(name) end
---end
---```
---@param path string Directory path to list
---@return string[]? files List of file/folder names, or `nil` on failure
---@return string? err Error message if listing failed
function PudimBasicsGl.studio.list_dir(path) end

---Get the **last modified time** of a file (Unix timestamp).
---
---Useful for **hot-reloading** assets when their file changes.
---
---### Example
---```lua
---local mtime = pb.studio.get_file_modified_time("script.lua")
---if mtime ~= last_mtime then reload() end
---```
---@param path string File path
---@return integer? time Unix timestamp of last modification, or `nil` on failure
---@return string? err Error message if failed
function PudimBasicsGl.studio.get_file_modified_time(path) end

---**Copy** a file from source to destination.
---
---Useful for exporting or packaging game assets.
---
---### Example
---```lua
---local ok, err = pb.studio.copy_file("assets/logo.png", "build/logo.png")
---```
---@param src string Source file path
---@param dest string Destination file path
---@return boolean success `true` if copy succeeded
---@return string? err Error message if copy failed
function PudimBasicsGl.studio.copy_file(src, dest) end

---Create a directory and any missing parents (like `mkdir -p`).
---@param path string
---@return true|nil ok
---@return string? error
function PudimBasicsGl.studio.make_dir(path) end

---`true/false` plus `"file"` or `"directory"`
---@param path string
---@return boolean exists
---@return "file"|"directory"|nil kind
function PudimBasicsGl.studio.exists(path) end

---Watch files and/or directories (one level deep) for changes.
---
---### Example
---```lua
---local watcher = pb.studio.watch({ ".", "shaders" })
---while running do
---    for _, path in ipairs(watcher:poll()) do
---        if path:match("%.lua$") then package.loaded.game = nil; game = require("game") end
---    end
---    ...
---end
---```
---@param paths string|string[]
---@return PudimBasicsGl.Watcher
function PudimBasicsGl.studio.watch(paths) end

--------------------------------------------------------------------------------
-- pb.ui: Immediate-mode GUI module (panels, buttons, sliders, checkboxes, text inputs, layouts)
--------------------------------------------------------------------------------

---@class (exact) PudimBasicsGl.UiLayoutOptions
---@field x? number
---@field y? number
---@field w? number
---@field direction? "column"|"row" Default `"column"`
---@field spacing? number Gap between items (default: theme spacing, or the parent's)
---@field item_height? number Default item height (default: theme item_height, or the parent's)
---@field item_width? number Fixed item width in a row
---@field columns? integer Split a row's width evenly between this many items

---@class (exact) PudimBasicsGl.UiTheme
---@field panel_bg? number[] Colors are `{r, g, b, a?}` (0–1)
---@field panel_header? number[]
---@field panel_border? number[]
---@field title_text? number[]
---@field text? number[]
---@field text_muted? number[] Placeholders
---@field button? number[] Default button color
---@field button_text? number[]
---@field border? number[]
---@field slider_bg? number[]
---@field slider_fill? number[]
---@field slider_fill_active? number[]
---@field input_bg? number[]
---@field accent? number[] Focus outline, check mark, caret
---@field header_height? number Panel title bar height
---@field padding? number
---@field spacing? number
---@field item_height? number Default widget height in layouts
---@field corner_radius? number `0` = square corners

---Immediate-mode GUI module (panels, buttons, sliders, checkboxes, text inputs, layouts)
---@class PudimBasicsGl.ui
PudimBasicsGl.ui = {}

---Set the font used by **all** UI widgets (labels, buttons, sliders).
---
---Must be called **before** `begin_frame()` (or at any time to switch fonts).
---The UI keeps the font alive while it uses it; `font:destroy()` also removes
---it from the UI, and `nil` clears it.
---
---### Example
---```lua
---local font = pb.text.load("font.ttf", 16)
---pb.ui.set_font(font)
---```
---@param font PudimBasicsGl.Font|nil The loaded font to use, or `nil`
function PudimBasicsGl.ui.set_font(font) end

---Begin a new **UI frame**.
---
---Call **once per frame** before any UI widgets. Reads the mouse state
---from the active window automatically.
---
---### Example
---```lua
---pb.renderer.begin_ui(W, H)
---pb.ui.begin_frame()
----- ... draw UI widgets ...
---pb.ui.end_frame()
---pb.renderer.end_ui()
---```
function PudimBasicsGl.ui.begin_frame() end

---End the current **UI frame** and flush all pending draws.
---
---Call **once per frame** after all UI widgets.
function PudimBasicsGl.ui.end_frame() end

---Draw a **text label** at the given position.
---
---Inside a layout, `x`/`y` can be omitted (the text is centered in the slot).
---
---### Example
---```lua
---pb.ui.label("Score: 1200", 10, 10, 1.0, 1.0, 1.0, 1.0)
---```
---@param text string The text to display
---@param x? number X position (omit inside a layout)
---@param y? number Y position
---@param r? number Red component (`0`–`1`, default `1`)
---@param g? number Green component (`0`–`1`, default `1`)
---@param b? number Blue component (`0`–`1`, default `1`)
---@param a? number Alpha component (`0`–`1`, default `1`)
---@overload fun(options: { text: string, x?: number, y?: number, color?: number[] })
function PudimBasicsGl.ui.label(text, x, y, r, g, b, a) end

---Draw a **panel** (dark rectangle with optional title bar).
---
---Returns the content area (below the title bar, inside the padding), ready
---for `ui.begin_layout`.
---
---### Example
---```lua
---pb.ui.panel("Inventory", 10, 10, 300, 400)
---```
---@param title? string Title text for the header bar (`nil` for no title)
---@param x number X position
---@param y number Y position
---@param w number Width
---@param h number Height
---@return number content_x
---@return number content_y
---@return number content_w
---@return number content_h
---@overload fun(options: { title?: string, x: number, y: number, w: number, h: number }): number, number, number, number
function PudimBasicsGl.ui.panel(title, x, y, w, h) end

---Draw an interactive **button**. Returns `true` when clicked (on mouse release).
---
---Each button needs a **unique** `id` string so the UI system can track
---hover and active state across frames.
---
---Also activated by Enter/Space while it has keyboard focus.
---
---### Example
---```lua
---if pb.ui.button("btn_play", "Play", 100, 200, 120, 40) then
---    start_game()
---end
---```
---@param id string Unique identifier for this button
---@param label string Text displayed on the button
---@param x? number X position (omit inside a layout)
---@param y? number Y position
---@param w? number Width (default 120, or the layout's)
---@param h? number Height (default: theme item_height)
---@param r? number Background red component (`0`–`1`, default: theme `button`)
---@param g? number Background green component
---@param b? number Background blue component
---@return boolean clicked `true` if the button was clicked this frame
---@overload fun(options: { id: string, label?: string, x?: number, y?: number, w?: number, h?: number, color?: number[] }): boolean
function PudimBasicsGl.ui.button(id, label, x, y, w, h, r, g, b) end

---Draw an interactive **slider** for adjusting a numeric value.
---
---Drag horizontally to change the value between `min` and `max`.
---Each slider needs a **unique** `id` string.
---
---Left/Right arrows move it while it has keyboard focus.
---
---### Example
---```lua
---volume = pb.ui.slider("vol", "Volume", 10, 100, 200, 20, volume, 0.0, 1.0)
---```
---@param id string Unique identifier for this slider
---@param label string Label text displayed on the slider
---@param x number|nil X position (`nil` inside a layout)
---@param y number|nil Y position
---@param w number|nil Width
---@param h number|nil Height
---@param value number Current value
---@param min number Minimum value
---@param max number Maximum value
---@return number value The (possibly updated) value
---@overload fun(options: { id: string, label?: string, value: number, min?: number, max?: number, step?: number, x?: number, y?: number, w?: number, h?: number }): number
function PudimBasicsGl.ui.slider(id, label, x, y, w, h, value, min, max) end

---Draw a **checkbox** with a label on its right. Click it (or focus it and
---press Enter/Space) to toggle.
---
---### Example
---```lua
---sound_on = pb.ui.checkbox("sound", "Sound", sound_on, 20, 80)
---sound_on = pb.ui.checkbox{ id = "sound", label = "Sound", checked = sound_on }  -- in a layout
---```
---@param id string
---@param label string
---@param checked boolean
---@param x? number
---@param y? number
---@param size? number Box size (default 20)
---@return boolean checked The new state
---@overload fun(options: { id: string, label?: string, checked: boolean, x?: number, y?: number, w?: number, h?: number }): boolean
function PudimBasicsGl.ui.checkbox(id, label, checked, x, y, size) end

---Single-line **text input** (UTF-8). Click it or Tab to it to type;
---Backspace deletes, Ctrl+V pastes, Enter submits, Esc / clicking elsewhere
---leaves it.
---
---### Example
---```lua
---local submitted
---name, _, submitted = pb.ui.text_input{ id = "name", text = name, placeholder = "Your name" }
---if submitted then save(name) end
---```
---@param id string
---@param text string Current text
---@param x? number
---@param y? number
---@param w? number
---@param h? number
---@return string text The (possibly edited) text
---@return boolean changed The text changed this frame
---@return boolean submitted Enter was pressed this frame
---@overload fun(options: { id: string, text: string, placeholder?: string, max_length?: integer, x?: number, y?: number, w?: number, h?: number }): string, boolean, boolean
function PudimBasicsGl.ui.text_input(id, text, x, y, w, h) end

---Start an automatic layout. Widgets without coordinates take its next slot.
---Without x/y the layout fills the next slot of the enclosing layout (nesting).
---
---### Example
---```lua
---local cx, cy, cw = pb.ui.panel("Settings", 20, 20, 260, 220)
---pb.ui.begin_layout(cx, cy, cw)
---volume = pb.ui.slider{ id = "vol", label = "Volume", value = volume }
---muted = pb.ui.checkbox{ id = "mute", label = "Mute", checked = muted }
---pb.ui.begin_layout(nil, nil, nil, { direction = "row", columns = 2 })
---if pb.ui.button("ok", "OK") then apply() end
---if pb.ui.button("cancel", "Cancel") then close() end
---pb.ui.end_layout()
---pb.ui.end_layout()
---```
---@param x? number
---@param y? number
---@param w? number
---@param options? PudimBasicsGl.UiLayoutOptions
---@overload fun(options: PudimBasicsGl.UiLayoutOptions)
function PudimBasicsGl.ui.begin_layout(x, y, w, options) end

---End the innermost layout.
---@return number used_width
---@return number used_height
function PudimBasicsGl.ui.end_layout() end

---Reserve the next slot of the current layout (for custom drawing).
---@param w? number Requested width (default: the layout's)
---@param h? number Requested height (default: the layout's item height)
---@return number x
---@return number y
---@return number w
---@return number h
function PudimBasicsGl.ui.layout_next(w, h) end

---Empty space in the current layout.
---@param size? number Default: theme spacing
function PudimBasicsGl.ui.spacer(size) end

---Id of the widget with keyboard focus, or `nil`.
---@return string?
function PudimBasicsGl.ui.get_focus() end

---Give keyboard focus to a widget (`nil` clears). Tab / Shift+Tab also move it.
---@param id string|nil
function PudimBasicsGl.ui.set_focus(id) end

---`true` while a text input has focus: skip game shortcuts (WASD...) then.
---@return boolean
function PudimBasicsGl.ui.wants_keyboard() end

---Change the UI look. Only the given keys change; `nil` restores the default.
---Unknown keys raise an error.
---
---### Example
---```lua
---pb.ui.set_theme{ button = { 0.8, 0.3, 0.4 }, accent = { 1, 0.8, 0.2 }, corner_radius = 6 }
---```
---@param theme PudimBasicsGl.UiTheme|nil
function PudimBasicsGl.ui.set_theme(theme) end

---A copy of the current theme (every key filled in).
---@return PudimBasicsGl.UiTheme
function PudimBasicsGl.ui.get_theme() end

--------------------------------------------------------------------------------
-- Short names of the types, kept for code annotated before 1.3
--------------------------------------------------------------------------------

---@alias Window PudimBasicsGl.Window
---@alias Color PudimBasicsGl.Color
---@alias PointList PudimBasicsGl.PointList
---@alias BlendMode PudimBasicsGl.BlendMode
---@alias Texture PudimBasicsGl.Texture
---@alias Sound PudimBasicsGl.Sound
---@alias SoundGroup PudimBasicsGl.SoundGroup
---@alias AudioLoadOptions PudimBasicsGl.AudioLoadOptions
---@alias Font PudimBasicsGl.Font
---@alias Shader PudimBasicsGl.Shader
---@alias Vec2 PudimBasicsGl.Vec2
---@alias Vec3 PudimBasicsGl.Vec3
---@alias Vec4 PudimBasicsGl.Vec4
---@alias Vec PudimBasicsGl.Vec
---@alias Watcher PudimBasicsGl.Watcher
---@alias UiLayoutOptions PudimBasicsGl.UiLayoutOptions
---@alias UiTheme PudimBasicsGl.UiTheme

return PudimBasicsGl
