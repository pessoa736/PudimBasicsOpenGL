# PudimBasicsGl API reference

<!-- GENERATED FILE, do not edit: the source is api/*.lua (lua scripts/gen_api.lua). -->

Every function, method, type and constant of the module, generated from the same
description as the editor annotations (`library/PudimBasicsGl.lua`). `pb` is
`require("PudimBasicsGl")`.

## Contents

- [pb](#pb)
- [pb.window](#pbwindow): Window management module
- [pb.renderer](#pbrenderer): 2D rendering module
- [pb.texture](#pbtexture): Texture loading and rendering module
- [pb.time](#pbtime): Time/delta time module
- [pb.input](#pbinput): Keyboard, mouse and gamepad input
- [pb.audio](#pbaudio): Audio loading and playback module
- [pb.text](#pbtext): Text rendering and font module
- [pb.camera](#pbcamera): 2D camera module
- [pb.shader](#pbshader): Custom shader module
- [pb.math](#pbmath): Vectors, matrices and utility functions
- [pb.studio](#pbstudio): Tools for building editors, studios, and exporters
- [pb.ui](#pbui): Immediate-mode GUI module (panels, buttons, sliders, checkboxes, text inputs, layouts)

## pb

PudimBasicsGl: a small 2D graphics library for Lua on OpenGL.

```lua
local pb = require("PudimBasicsGl")
```

- `pb.VERSION` (`string`): Library version, `"MAJOR.MINOR.PATCH"`

#### `pb.set_log_level(level)`

Set how much the library logs (always to **stderr**, never stdout).

Default is `"warn"`. `"info"` also shows the OpenGL version and loaded
assets. The `PB_LOG_LEVEL` environment variable sets the initial level.

| Parameter | Type | Description |
|---|---|---|
| `level` | `PudimBasicsGl.LogLevel` |  |

```lua
pb.set_log_level("info")
```

#### `pb.get_log_level()`

Get the current log level.

| Returns | Description |
|---|---|
| `PudimBasicsGl.LogLevel` `level` |  |

#### `pb.run(config)`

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
with a traceback.

| Parameter | Type | Description |
|---|---|---|
| `config` | `RunConfig` | Window settings and callbacks |

```lua
local x = 100

pb.run {
    title = "My game",
    update = function(dt)
        if pb.input.is_key_pressed(pb.input.KEY_RIGHT) then x = x + 200 * dt end
    end,
    draw = function(w, h)
        pb.renderer.rect_filled(x, h / 2 - 16, 32, 32, 1, 0.8, 0.2)
    end,
}
```

### RunConfig

Settings and callbacks of `pb.run`. Every field is optional; unknown fields
raise an error (a typo such as `updat` would otherwise be ignored).

| Field | Type | Description |
|---|---|---|
| `title?` | `string` | Window title (default `"PudimBasicsGl"`) |
| `width?` | `integer` | Window width (default `800`) |
| `height?` | `integer` | Window height (default `600`) |
| `resizable?` | `boolean` | Let the user resize the window (default `true`) |
| `vsync?` | `boolean` | Cap the frame rate to the monitor (default `true`) |
| `fullscreen?` | `boolean` | Start in fullscreen (default `false`) |
| `clear_color?` | `number[]\|Color\|false` | Background `{r, g, b, a?}` cleared every frame (default dark gray); `false` skips the clear |
| `fixed_dt?` | `number` | Call `update` with this fixed step (seconds), as many times as needed per frame |
| `max_dt?` | `number` | Longest frame time passed on, so a pause (debugger, dragging the window) does not make the game jump (default `0.25`) |
| `load?` | `fun(window: Window)` | Called once, after the window and the renderer exist |
| `update?` | `fun(dt: number)` | Called every frame (or every `fixed_dt`) with the elapsed seconds |
| `draw?` | `fun(width: integer, height: integer)` | Called every frame between `renderer.begin` and `renderer.finish`; the size is in framebuffer pixels |
| `draw_ui?` | `fun(width: integer, height: integer)` | Called after `draw` in screen space (`renderer.begin_ui`), for HUDs and `pb.ui` widgets |
| `resize?` | `fun(width: integer, height: integer)` | The framebuffer was resized |
| `focus?` | `fun(focused: boolean)` | The window gained or lost focus |
| `quit?` | `fun()` | The window is closing (after the last frame, before it is destroyed) |

### LogLevel

How much the library logs (see `pb.set_log_level`).

| Value | Meaning |
|---|---|
| `"none"` | nothing |
| `"error"` | errors only |
| `"warn"` | errors and warnings (default) |
| `"info"` | also the OpenGL version and loaded assets |
| `"debug"` | everything |

## pb.window

Window management module

#### `pb.window.create(width, height, title)`

Create a new **GLFW window** with an OpenGL context.

Must be called **before** creating textures, fonts or shaders.
The new window becomes the **current** one (target of drawing, input and UI).
Several windows may exist at once: they share textures, fonts and shaders.
Use `make_current()` to switch between them.

| Parameter | Type | Description |
|---|---|---|
| `width` | `integer` | Window width in pixels |
| `height` | `integer` | Window height in pixels |
| `title` | `string` | Window title |

| Returns | Description |
|---|---|
| `Window?` `window` | The created window, or `nil` on failure |
| `string?` `error` | Error message if creation failed |

```lua
local window = pb.window.create(800, 600, "My Game")
```

#### `pb.window.destroy(window)`

Destroy a window and **free all associated resources**.

Call this at the end of your program to clean up. A new window can be
created afterwards. Textures, fonts and shaders created while no other
window remains alive become invalid (`is_valid()` returns `false`); fonts
rebuild themselves automatically on the next window. If the destroyed
window was current, another live window becomes current.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to destroy |

```lua
pb.window.destroy(window)
```

#### `pb.window.should_close(window)`

Check if the window should close (e.g. user clicked the **X** button).

Typically used as the main loop condition.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to check |

| Returns | Description |
|---|---|
| `boolean` `should_close` | `true` if the window should close |

```lua
while not pb.window.should_close(window) do
    -- game loop
end
```

#### `pb.window.close(window)`

Signal that the window should close.

After calling this, `should_close()` will return `true`.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to close |

```lua
if pb.input.is_key_pressed(pb.input.KEY_ESCAPE) then
    pb.window.close(window)
end
```

#### `pb.window.swap_buffers(window)`

Swap the **front and back buffers** (present the rendered frame).

Call once per frame at the **end** of the render loop.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to swap buffers for |

#### `pb.window.poll_events()`

Poll for pending window/input events.

Call **once per frame**, typically at the end of the loop. It also starts
a new input frame: the "just pressed/released" states, scroll and typed text
of `pb.input` refer to the events it delivered.

#### `pb.window.make_current(window)`

Make the window's OpenGL context **current**.

Drawing (`renderer`, `texture`, `text`), `input` queries and `ui` always
target the current window. Only needed when you use more than one window.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to make current |

```lua
pb.window.make_current(editor)
-- draw the editor...
pb.window.swap_buffers(editor)
pb.window.make_current(preview)
-- draw the preview...
pb.window.swap_buffers(preview)
```

#### `pb.window.is_current(window)`

Check whether the window is the **current** one.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to check |

| Returns | Description |
|---|---|
| `boolean` `current` | `true` if drawing/input target this window |

#### `pb.window.get_framebuffer_size(window)`

Get the **framebuffer** size in pixels.

On HiDPI screens this is larger than `get_size()`. Use it when exact
pixels matter (e.g. `renderer.begin` for pixel-perfect drawing, `read_pixel`).

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to query |

| Returns | Description |
|---|---|
| `integer` `width` | Framebuffer width in pixels |
| `integer` `height` | Framebuffer height in pixels |

#### `pb.window.get_size(window)`

Get the current window size in pixels.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to query |

| Returns | Description |
|---|---|
| `integer` `width` | Window width in pixels |
| `integer` `height` | Window height in pixels |

```lua
local w, h = pb.window.get_size(window)
print("Window is " .. w .. "x" .. h)
```

#### `pb.window.set_size(window, width, height)`

Set the window size.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to modify |
| `width` | `integer` | New width in pixels |
| `height` | `integer` | New height in pixels |

#### `pb.window.set_title(window, title)`

Set the window title text.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to modify |
| `title` | `string` | The new window title |

#### `pb.window.get_handle(window)`

Get the native **GLFW** window handle (for advanced / interop use).

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |

| Returns | Description |
|---|---|
| `lightuserdata` `handle` | The GLFW window pointer (`GLFWwindow*`) |

#### `pb.window.set_vsync(window, enabled)`

Enable or disable **VSync** (vertical synchronization).

When enabled, the frame rate is capped to the monitor's refresh rate.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |
| `enabled` | `boolean` | `true` to enable VSync, `false` to disable |

#### `pb.window.get_vsync(window)`

Check if **VSync** is currently enabled.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |

| Returns | Description |
|---|---|
| `boolean` `vsync` | `true` if VSync is enabled |

#### `pb.window.set_fullscreen(window, fullscreen)`

Set fullscreen or windowed mode.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |
| `fullscreen` | `boolean` | `true` for fullscreen, `false` for windowed |

#### `pb.window.is_fullscreen(window)`

Check if the window is in fullscreen mode.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |

| Returns | Description |
|---|---|
| `boolean` `fullscreen` | `true` if fullscreen |

#### `pb.window.toggle_fullscreen(window)`

Toggle between fullscreen and windowed mode.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |

#### `pb.window.get_position(window)`

Get the window position on screen.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |

| Returns | Description |
|---|---|
| `integer` `x` | X position on screen |
| `integer` `y` | Y position on screen |

#### `pb.window.set_position(window, x, y)`

Set the window position on screen.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |
| `x` | `integer` | X position on screen |
| `y` | `integer` | Y position on screen |

#### `pb.window.focus(window)`

Bring the window to front and give it input **focus**.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window to focus |

#### `pb.window.is_focused(window)`

Check if the window currently has input focus.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |

| Returns | Description |
|---|---|
| `boolean` `focused` | `true` if window has focus |

#### `pb.window.set_resizable(window, resizable)`

Enable or disable **window resizing** by the user.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` | The window |
| `resizable` | `boolean` | `true` to allow resizing |

#### `pb.window.on_resize(window, fn?)`

Call `fn(width, height)` when the window's framebuffer is resized.

Called from `window.poll_events()` (not from inside GLFW), so errors raised
by `fn` propagate from `poll_events`. Pass `nil` to remove the callback.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` |  |
| `fn?` | `fun(width: integer, height: integer)\|nil` |  |

```lua
pb.window.on_resize(win, function(w, h) print("new size", w, h) end)
```

#### `pb.window.on_focus(window, fn?)`

Call `fn(focused)` when the window gains or loses keyboard focus.
Called from `window.poll_events()`; `nil` removes the callback.

| Parameter | Type | Description |
|---|---|---|
| `window` | `Window` |  |
| `fn?` | `fun(focused: boolean)\|nil` |  |

### Window

A window with its OpenGL context (userdata), made with `pb.window.create`.

Every `pb.window` function that takes a window also works as a method:
`window:swap_buffers()` is `pb.window.swap_buffers(window)`. `tostring(window)`
shows its size and title, and `pairs(window)` lists its methods.

```lua
local window = pb.window.create(800, 600, "Game")
while not window:should_close() do
    -- ...
    window:swap_buffers()
    pb.window.poll_events()
end
window:destroy()
```

Every `pb.window` function that takes a Window as its first argument is also a method: `window:swap_buffers()` is `pb.window.swap_buffers(window)`.

## pb.renderer

2D rendering module

#### `pb.renderer.init()`

Initialize the **OpenGL renderer** for the current window.

Creates the built-in shaders and buffers. Optional: they are also created
on first use, but calling it right after `window.create` reports driver /
shader problems early instead of drawing nothing.

| Returns | Description |
|---|---|
| `boolean?` `ok` | `true` on success, `nil` on failure |
| `string?` `error` | Error message (e.g. shader compile log) on failure |

```lua
local window = pb.window.create(800, 600, "Game")
assert(pb.renderer.init())
```

#### `pb.renderer.clear(r, g, b, a?)`

Clear the screen with a solid color.

Call at the **beginning** of each frame before drawing.

| Parameter | Type | Description |
|---|---|---|
| `r` | `number` | Red component (`0.0` – `1.0`) |
| `g` | `number` | Green component (`0.0` – `1.0`) |
| `b` | `number` | Blue component (`0.0` – `1.0`) |
| `a?` | `number` | Alpha component (`0.0` – `1.0`), defaults to `1.0` |

```lua
pb.renderer.clear(0.1, 0.1, 0.15, 1.0)  -- dark blue-gray
```

#### `pb.renderer.begin(width, height)`

Begin a **2D rendering batch** with camera-aware projection.

Sets up the projection matrix using the current camera state.
All draw calls between `begin()` and `finish()` are batched
for efficient rendering.

| Parameter | Type | Description |
|---|---|---|
| `width` | `integer` | Screen/viewport width |
| `height` | `integer` | Screen/viewport height |

```lua
local w, h = pb.window.get_size(window)
pb.renderer.begin(w, h)
-- draw stuff...
pb.renderer.finish()
```

#### `pb.renderer.finish()`

End the 2D rendering batch and **flush** all pending geometry to the GPU.

Pair with `pb.renderer.begin()`.

#### `pb.renderer.flush()`

Flush the current primitive batch **without** ending the render pass.

Useful when you need to force draw order between different batch types
(primitives → textures → text). With auto-flush batch switching this is
rarely needed.

#### `pb.renderer.pixel(x, y, r, g?, b?, a?)`

Draw a single **pixel** (point).

Size can be changed with `set_point_size()`.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | X coordinate |
| `y` | `number` | Y coordinate |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

#### `pb.renderer.line(x1, y1, x2, y2, r, g?, b?, a?)`

Draw a **line** between two points.

Width can be changed with `set_line_width()`.

| Parameter | Type | Description |
|---|---|---|
| `x1` | `number` | Start X coordinate |
| `y1` | `number` | Start Y coordinate |
| `x2` | `number` | End X coordinate |
| `y2` | `number` | End Y coordinate |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

```lua
pb.renderer.line(0, 0, 100, 100, 1.0, 0.0, 0.0, 1.0)  -- red diagonal
```

#### `pb.renderer.rect(x, y, width, height, r, g?, b?, a?)`

Draw a **rectangle outline** (wireframe).

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | X coordinate (top-left) |
| `y` | `number` | Y coordinate (top-left) |
| `width` | `number` | Rectangle width |
| `height` | `number` | Rectangle height |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

```lua
pb.renderer.rect(10, 10, 200, 100, 0.0, 1.0, 0.0, 1.0)  -- green outline
```

#### `pb.renderer.rect_filled(x, y, width, height, r, g?, b?, a?)`

Draw a **filled rectangle**.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | X coordinate (top-left) |
| `y` | `number` | Y coordinate (top-left) |
| `width` | `number` | Rectangle width |
| `height` | `number` | Rectangle height |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

```lua
pb.renderer.rect_filled(50, 50, 120, 80, 0.2, 0.5, 0.9, 1.0)
```

#### `pb.renderer.circle(cx, cy, radius, r, g?, b?, a?)`

Draw a **circle outline**.

| Parameter | Type | Description |
|---|---|---|
| `cx` | `number` | Center X coordinate |
| `cy` | `number` | Center Y coordinate |
| `radius` | `number` | Circle radius in pixels |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

#### `pb.renderer.circle_filled(cx, cy, radius, r, g?, b?, a?)`

Draw a **filled circle**.

| Parameter | Type | Description |
|---|---|---|
| `cx` | `number` | Center X coordinate |
| `cy` | `number` | Center Y coordinate |
| `radius` | `number` | Circle radius in pixels |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

```lua
pb.renderer.circle_filled(200, 200, 50, 1.0, 0.5, 0.0, 1.0)  -- orange
```

#### `pb.renderer.triangle(x1, y1, x2, y2, x3, y3, r, g?, b?, a?)`

Draw a **triangle outline**.

| Parameter | Type | Description |
|---|---|---|
| `x1` | `number` | First vertex X |
| `y1` | `number` | First vertex Y |
| `x2` | `number` | Second vertex X |
| `y2` | `number` | Second vertex Y |
| `x3` | `number` | Third vertex X |
| `y3` | `number` | Third vertex Y |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

#### `pb.renderer.triangle_filled(x1, y1, x2, y2, x3, y3, r, g?, b?, a?)`

Draw a **filled triangle**.

| Parameter | Type | Description |
|---|---|---|
| `x1` | `number` | First vertex X |
| `y1` | `number` | First vertex Y |
| `x2` | `number` | Second vertex X |
| `y2` | `number` | Second vertex Y |
| `x3` | `number` | Third vertex X |
| `y3` | `number` | Third vertex Y |
| `r` | `number\|Color` | Red component or `Color` table |
| `g?` | `number` | Green component (if `r` is number) |
| `b?` | `number` | Blue component (if `r` is number) |
| `a?` | `number` | Alpha component (if `r` is number) |

```lua
pb.renderer.triangle_filled(100, 10, 50, 90, 150, 90, 0.0, 0.8, 0.3, 1.0)
```

#### `pb.renderer.set_point_size(size)`

Set the **point size** for `pixel()` drawing.

| Parameter | Type | Description |
|---|---|---|
| `size` | `number` | Point size in pixels (default `1.0`, minimum `1.0`) |

#### `pb.renderer.get_point_size()`

Get the current point size.

| Returns | Description |
|---|---|
| `number` `size` | Point size in pixels |

#### `pb.renderer.set_line_width(width)`

Set the **line width** for `line()` and outline drawing
(`rect`, `circle`, `triangle`).

Widths above `1` are drawn as triangles, so they work on every driver
(the OpenGL core profile has no wide lines). Lines use butt caps; `rect`
and `circle` outlines are centered on the shape's edge.

| Parameter | Type | Description |
|---|---|---|
| `width` | `number` | Line width in pixels (default `1.0`, minimum `1.0`) |

#### `pb.renderer.get_line_width()`

Get the current line width.

| Returns | Description |
|---|---|
| `number` `width` | Line width in pixels |

#### `pb.renderer.polyline(points, r, g?, b?, a?)`

Draw an open line through the points (uses `set_line_width`).

| Parameter | Type | Description |
|---|---|---|
| `points` | `PointList` | At least 2 points |
| `r` | `number\|Color` | Red (`0`–`1`) or a color table |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `pb.renderer.polygon(points, r, g?, b?, a?)`

Draw the outline of a closed polygon.

| Parameter | Type | Description |
|---|---|---|
| `points` | `PointList` | At least 2 points |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `pb.renderer.polygon_filled(points, r, g?, b?, a?)`

Fill a simple polygon, convex **or concave** (no self-intersections).

| Parameter | Type | Description |
|---|---|---|
| `points` | `PointList` | At least 3 points |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

```lua
pb.renderer.polygon_filled({ 0,0, 100,0, 100,40, 40,40, 40,100, 0,100 }, 1, 0.5, 0)  -- an "L"
```

#### `pb.renderer.arc(cx, cy, radius, start_deg, end_deg, r, g?, b?, a?)`

Draw an arc. Angles in **degrees**: `0` points right (+x) and angles grow
clockwise on screen (y points down), so `0 → 90` is the bottom-right quarter.

| Parameter | Type | Description |
|---|---|---|
| `cx` | `number` |  |
| `cy` | `number` |  |
| `radius` | `number` |  |
| `start_deg` | `number` |  |
| `end_deg` | `number` |  |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `pb.renderer.arc_filled(cx, cy, radius, start_deg, end_deg, r, g?, b?, a?)`

Fill a pie slice (same angle convention as `arc`).

| Parameter | Type | Description |
|---|---|---|
| `cx` | `number` |  |
| `cy` | `number` |  |
| `radius` | `number` |  |
| `start_deg` | `number` |  |
| `end_deg` | `number` |  |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `pb.renderer.rect_rounded(x, y, w, h, radius, r, g?, b?, a?)`

Draw a rounded rectangle outline. `radius` is clamped to half the smaller side.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `w` | `number` |  |
| `h` | `number` |  |
| `radius` | `number` |  |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `pb.renderer.rect_rounded_filled(x, y, w, h, radius, r, g?, b?, a?)`

Fill a rounded rectangle.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `w` | `number` |  |
| `h` | `number` |  |
| `radius` | `number` |  |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `pb.renderer.set_blend_mode(mode)`

Set how new pixels combine with what is already drawn (pending draws are
flushed first). Applies to primitives, textures and text.

| Parameter | Type | Description |
|---|---|---|
| `mode` | `BlendMode` |  |

#### `pb.renderer.get_blend_mode()`

Current blend mode

| Returns | Description |
|---|---|
| `BlendMode` `mode` |  |

#### `pb.renderer.set_target(texture?)`

Draw into a texture made with `pb.texture.create_target` instead of the
window; `nil` goes back to the window.

Pending draws are flushed; viewport and projection follow the target size
(the camera still applies; use `begin_ui` for plain pixels). `read_pixel`
reads the target while it is bound. `renderer.finish()` also returns to the
window.

| Parameter | Type | Description |
|---|---|---|
| `texture?` | `Texture\|nil` |  |

| Returns | Description |
|---|---|
| `true\|nil` `ok` |  |
| `string?` `error` |  |

```lua
local canvas = pb.texture.create_target(320, 180)
-- each frame:
pb.renderer.begin(w, h)
pb.renderer.set_target(canvas)
pb.renderer.clear(0, 0, 0, 0)
draw_world()
pb.renderer.set_target(nil)
canvas:draw(0, 0, w, h)       -- scaled up (use canvas:set_filter("nearest") for pixel art)
pb.renderer.finish()
```

#### `pb.renderer.get_target()`

The texture currently drawn into, or `nil` for the window.

| Returns | Description |
|---|---|
| `Texture\|nil` |  |

#### `pb.renderer.color(r, g?, b?, a?)`

Create a `Color` table from float components.

| Parameter | Type | Description |
|---|---|---|
| `r` | `number\|integer` | Red (`0.0`–`1.0`) or hex integer (`0xRRGGBB`) |
| `g?` | `number` | Green (`0.0`–`1.0`) |
| `b?` | `number` | Blue (`0.0`–`1.0`) |
| `a?` | `number` | Alpha (`0.0`–`1.0`), defaults to `1.0` |

| Returns | Description |
|---|---|
| `Color` `color` | The color table |

```lua
local red = pb.renderer.color(1.0, 0.0, 0.0)
local hex = pb.renderer.color(0xFF6600)  -- from hex
```

#### `pb.renderer.color255(r, g, b, a?)`

Create a `Color` table from **integer** values `0`–`255`.

| Parameter | Type | Description |
|---|---|---|
| `r` | `integer` | Red component (`0`–`255`) |
| `g` | `integer` | Green component (`0`–`255`) |
| `b` | `integer` | Blue component (`0`–`255`) |
| `a?` | `integer` | Alpha component (`0`–`255`), defaults to `255` |

| Returns | Description |
|---|---|
| `Color` `color` | The color table (internally converted to `0.0`–`1.0`) |

```lua
local coral = pb.renderer.color255(255, 127, 80)
```

#### `pb.renderer.color_unpack(color)`

Unpack a `Color` table into four float values.

| Parameter | Type | Description |
|---|---|---|
| `color` | `Color` | The color table to unpack |

| Returns | Description |
|---|---|
| `number` `r` | Red (`0.0`–`1.0`) |
| `number` `g` | Green (`0.0`–`1.0`) |
| `number` `b` | Blue (`0.0`–`1.0`) |
| `number` `a` | Alpha (`0.0`–`1.0`) |

```lua
local r, g, b, a = pb.renderer.color_unpack(pb.renderer.colors.RED)
```

#### `pb.renderer.set_clear_color(r, g, b, a?)`

Set the default clear color used by `clear()`.

| Parameter | Type | Description |
|---|---|---|
| `r` | `number` | Red (`0.0`–`1.0`) |
| `g` | `number` | Green (`0.0`–`1.0`) |
| `b` | `number` | Blue (`0.0`–`1.0`) |
| `a?` | `number` | Alpha (`0.0`–`1.0`), defaults to `1.0` |

#### `pb.renderer.enable_depth_test(enable)`

Enable or disable **depth testing**.

> **Note:** Depth testing is disabled by default in this 2D engine.

| Parameter | Type | Description |
|---|---|---|
| `enable` | `boolean` | `true` to enable, `false` to disable |

#### `pb.renderer.enable_blend(enable)`

Enable or disable **alpha blending**.

Blending is enabled by default with `SRC_ALPHA, ONE_MINUS_SRC_ALPHA`.
Same as `set_blend_mode(enable and "alpha" or "none")`.

| Parameter | Type | Description |
|---|---|---|
| `enable` | `boolean` | `true` to enable, `false` to disable |

#### `pb.renderer.set_viewport(x, y, width, height)`

Set the OpenGL **viewport** rectangle.

| Parameter | Type | Description |
|---|---|---|
| `x` | `integer` | Viewport X offset |
| `y` | `integer` | Viewport Y offset |
| `width` | `integer` | Viewport width |
| `height` | `integer` | Viewport height |

#### `pb.renderer.get_info()`

Get **OpenGL** driver information.

| Returns | Description |
|---|---|
| `RendererInfo` `info` | `version`, `renderer`, `vendor` and `glsl_version` |

```lua
local info = pb.renderer.get_info()
print(info.version)   -- e.g. "4.6 (Core Profile) Mesa 26.0.1"
print(info.renderer)  -- e.g. "AMD Radeon RX 6600"
```

#### `pb.renderer.begin_ui(width, height)`

Start **UI rendering mode** (screen-space, ignores camera).

Everything drawn between `begin_ui()` and `end_ui()` stays fixed on screen,
unaffected by camera position, zoom or rotation.
Useful for **HUD**, health bars, score display, menus, etc.

| Parameter | Type | Description |
|---|---|---|
| `width` | `integer` | Screen width in pixels |
| `height` | `integer` | Screen height in pixels |

```lua
pb.renderer.begin_ui(W, H)
-- draw HUD elements here (fixed on screen)
pb.renderer.end_ui()
```

#### `pb.renderer.end_ui()`

End **UI rendering mode** and restore camera-based projection.

#### `pb.renderer.rect_gradient(x, y, width, height, top_r, top_g?, top_b?, top_a?, bot_r?, bot_g?, bot_b?, bot_a?)`

Draw a filled rectangle with a **vertical gradient** (top → bottom).

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | X position |
| `y` | `number` | Y position |
| `width` | `number` | Rectangle width |
| `height` | `number` | Rectangle height |
| `top_r` | `number\|Color` | Top color red (`0.0`–`1.0`) or a `Color` table |
| `top_g?` | `number` | Top color green |
| `top_b?` | `number` | Top color blue |
| `top_a?` | `number` | Top color alpha |
| `bot_r?` | `number\|Color` | Bottom color red (`0.0`–`1.0`) or a `Color` table |
| `bot_g?` | `number` | Bottom color green |
| `bot_b?` | `number` | Bottom color blue |
| `bot_a?` | `number` | Bottom color alpha |

Also: `fun(x: number, y: number, width: number, height: number, top_color: Color, bottom_color: Color)`

```lua
pb.renderer.rect_gradient(0, 0, 800, 600,
    0.1, 0.1, 0.3, 1.0,   -- top: dark blue
    0.0, 0.0, 0.0, 1.0)   -- bottom: black
```

#### `pb.renderer.read_pixel(x, y, screen_height)`

Read a pixel's color from the **framebuffer** (GPU readback).

Useful for automated testing or color picking. Coordinates use
**top-left** origin (the Y-flip is handled internally) and are
**framebuffer pixels** (see `window.get_framebuffer_size`). Pending
batches are flushed first, so everything drawn so far is visible.

| Parameter | Type | Description |
|---|---|---|
| `x` | `integer` | X coordinate (screen-space) |
| `y` | `integer` | Y coordinate (screen-space, top-left origin) |
| `screen_height` | `integer` | Height of the screen (needed for OpenGL Y-flip) |

| Returns | Description |
|---|---|
| `integer` `r` | Red (`0`–`255`) |
| `integer` `g` | Green (`0`–`255`) |
| `integer` `b` | Blue (`0`–`255`) |
| `integer` `a` | Alpha (`0`–`255`) |

```lua
local r, g, b, a = pb.renderer.read_pixel(100, 50, screen_height)
```

#### `pb.renderer.colors`

Predefined colors (`Color` tables). Read-only by convention: copy before changing one.

| Name | Value | Description |
|---|---|---|
| `pb.renderer.colors.WHITE` | `{ r = 1.0, g = 1.0, b = 1.0, a = 1.0 }` |  |
| `pb.renderer.colors.BLACK` | `{ r = 0.0, g = 0.0, b = 0.0, a = 1.0 }` |  |
| `pb.renderer.colors.RED` | `{ r = 1.0, g = 0.0, b = 0.0, a = 1.0 }` |  |
| `pb.renderer.colors.GREEN` | `{ r = 0.0, g = 1.0, b = 0.0, a = 1.0 }` |  |
| `pb.renderer.colors.BLUE` | `{ r = 0.0, g = 0.0, b = 1.0, a = 1.0 }` |  |
| `pb.renderer.colors.YELLOW` | `{ r = 1.0, g = 1.0, b = 0.0, a = 1.0 }` |  |
| `pb.renderer.colors.CYAN` | `{ r = 0.0, g = 1.0, b = 1.0, a = 1.0 }` |  |
| `pb.renderer.colors.MAGENTA` | `{ r = 1.0, g = 0.0, b = 1.0, a = 1.0 }` |  |
| `pb.renderer.colors.ORANGE` | `{ r = 1.0, g = 0.5, b = 0.0, a = 1.0 }` |  |
| `pb.renderer.colors.PURPLE` | `{ r = 0.5, g = 0.0, b = 0.5, a = 1.0 }` |  |
| `pb.renderer.colors.GRAY` | `{ r = 0.5, g = 0.5, b = 0.5, a = 1.0 }` |  |
| `pb.renderer.colors.DARK_GRAY` | `{ r = 0.25, g = 0.25, b = 0.25, a = 1.0 }` |  |
| `pb.renderer.colors.LIGHT_GRAY` | `{ r = 0.75, g = 0.75, b = 0.75, a = 1.0 }` |  |

### Color

A color with components from `0` to `1`, as made by `pb.renderer.color`.
Drawing functions take either one `Color` table or the `r, g, b, a?` numbers.

| Field | Type | Description |
|---|---|---|
| `r` | `number` | Red component (0.0 - 1.0) |
| `g` | `number` | Green component (0.0 - 1.0) |
| `b` | `number` | Blue component (0.0 - 1.0) |
| `a` | `number?` | Alpha component (0.0 - 1.0), defaults to 1.0 |

### RendererInfo

OpenGL driver information returned by `pb.renderer.get_info` (empty without a window).

| Field | Type | Description |
|---|---|---|
| `version` | `string` | OpenGL version, e.g. `"4.6 (Core Profile) Mesa 26.0.1"` |
| `renderer` | `string` | GPU name, e.g. `"AMD Radeon RX 6600"` |
| `vendor` | `string` | Driver vendor |
| `glsl_version` | `string` | Shading language version |

### PointList

A list of points: flat `{x1, y1, x2, y2, ...}` or nested `{{x, y}, ...}`.

`number[]|number[][]`

### BlendMode

| Value | Meaning |
|---|---|
| `"alpha"` | normal transparency (default) |
| `"add"` | additive: glow, light, particles |
| `"multiply"` | darken: shadows, tinting |
| `"premultiplied"` | colors already multiplied by alpha (e.g. render targets drawn again) |
| `"none"` | overwrite, alpha ignored |

## pb.texture

Texture loading and rendering module

#### `pb.texture.load(filepath)`

Load a texture from an image file.

Supports **PNG**, **JPG**, **BMP**, **TGA** and other formats via `stb_image`.

Returns `nil, error_string` on failure (does **not** throw).

| Parameter | Type | Description |
|---|---|---|
| `filepath` | `string` | Path to the image file |

| Returns | Description |
|---|---|
| `Texture?` `texture` | The loaded texture, or `nil` on failure |
| `string?` `error` | Error message if loading failed |

```lua
local tex, err = pb.texture.load("assets/player.png")
if not tex then print("Error: " .. err) end
```

#### `pb.texture.load_with_colorkey(filepath, r, g, b)`

Load a texture with **chroma key** transparency.

Pixels matching the `(r, g, b)` color are made fully transparent.
Useful for sprite sheets that use a solid background color instead of alpha.

| Parameter | Type | Description |
|---|---|---|
| `filepath` | `string` | Path to the image file |
| `r` | `integer` | Red component of the chroma key (`0`–`255`) |
| `g` | `integer` | Green component of the chroma key (`0`–`255`) |
| `b` | `integer` | Blue component of the chroma key (`0`–`255`) |

| Returns | Description |
|---|---|
| `Texture?` `texture` | The loaded texture, or `nil` on failure |
| `string?` `error` | Error message if loading failed |

```lua
-- Make magenta (255, 0, 255) pixels transparent
local tex = pb.texture.load_with_colorkey("sprite.bmp", 255, 0, 255)
```

#### `pb.texture.create(width, height, data?)`

Create an **empty texture** with optional RGBA pixel data.

| Parameter | Type | Description |
|---|---|---|
| `width` | `integer` | Texture width in pixels |
| `height` | `integer` | Texture height in pixels |
| `data?` | `integer[]` | Optional array of RGBA bytes (`width * height * 4` values, each `0`–`255`) |

| Returns | Description |
|---|---|
| `Texture?` `texture` | The created texture, or `nil` on failure |
| `string?` `error` | Error message if creation failed |

```lua
-- Create a 2x2 red/blue checkerboard
local data = {
    255,0,0,255,   0,0,255,255,
    0,0,255,255,   255,0,0,255,
}
local tex = pb.texture.create(2, 2, data)
```

#### `pb.texture.flush()`

Flush pending texture draws to the GPU.

Normally handled automatically by batch switching.

#### `pb.texture.create_target(width, height)`

Create an empty, transparent texture you can draw into with
`pb.renderer.set_target`. Like loaded images, row 0 is the top.

| Parameter | Type | Description |
|---|---|---|
| `width` | `integer` |  |
| `height` | `integer` |  |

| Returns | Description |
|---|---|
| `Texture?` `texture` |  |
| `string?` `error` |  |

### Texture

An image on the GPU (userdata), made with `pb.texture.load`, `create` or
`create_target`. Freed by the garbage collector or by `destroy()`.

Drawing methods use the current window and batch with the other draws.
After `destroy()` they do nothing. `tostring(texture)` shows its size.

```lua
local player = assert(pb.texture.load("assets/player.png"))
player:draw(100, 100)                    -- original size
player:draw(100, 100, 64, 64)            -- scaled
player:draw_ex(200, 100, 64, 64, 45)     -- rotated 45 degrees around its center
```

#### `texture:draw(x, y, width?, height?)`

Draw the texture with its top-left corner at `(x, y)`.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | Left edge |
| `y` | `number` | Top edge |
| `width?` | `number` | Drawn width (default: the texture width) |
| `height?` | `number` | Drawn height (default: the texture height) |

#### `texture:draw_tinted(x, y, width, height, r, g, b, a?)`

Draw the texture multiplied by a color (`1, 1, 1` keeps the original colors).

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `width` | `number` |  |
| `height` | `number` |  |
| `r` | `number` | Red multiplier (`0`–`1`) |
| `g` | `number` | Green multiplier |
| `b` | `number` | Blue multiplier |
| `a?` | `number` | Opacity (default `1`) |

#### `texture:draw_rotated(x, y, width, height, angle)`

Draw the texture rotated around its center.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `width` | `number` |  |
| `height` | `number` |  |
| `angle` | `number` | Degrees, clockwise on screen |

#### `texture:draw_ex(x, y, width, height, angle, origin_x?, origin_y?, r?, g?, b?, a?)`

Draw with rotation around any origin and a tint.

The origin is relative to the drawn size: `0, 0` is the top-left corner,
`0.5, 0.5` (default) the center, `1, 1` the bottom-right corner.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `width` | `number` |  |
| `height` | `number` |  |
| `angle` | `number` | Degrees, clockwise on screen |
| `origin_x?` | `number` | Rotation origin, `0`–`1` (default `0.5`) |
| `origin_y?` | `number` | Rotation origin, `0`–`1` (default `0.5`) |
| `r?` | `number` | Tint (default `1`) |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `texture:draw_region(x, y, width, height, src_x, src_y, src_width, src_height)`

Draw part of the texture (a sprite sheet frame) into the rectangle `x, y, width, height`.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `width` | `number` |  |
| `height` | `number` |  |
| `src_x` | `number` | Left of the region, in texture pixels |
| `src_y` | `number` | Top of the region, in texture pixels |
| `src_width` | `number` |  |
| `src_height` | `number` |  |

```lua
-- 4 frames of 32x32 side by side
local frame = math.floor(pb.time.get() * 8) % 4
sheet:draw_region(x, y, 64, 64, frame * 32, 0, 32, 32)
```

#### `texture:draw_region_ex(x, y, width, height, src_x, src_y, src_width, src_height, angle?, origin_x?, origin_y?, r?, g?, b?, a?)`

`draw_region` with the rotation, origin and tint of `draw_ex`.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |
| `width` | `number` |  |
| `height` | `number` |  |
| `src_x` | `number` |  |
| `src_y` | `number` |  |
| `src_width` | `number` |  |
| `src_height` | `number` |  |
| `angle?` | `number` | Degrees (default `0`) |
| `origin_x?` | `number` | Default `0.5` |
| `origin_y?` | `number` | Default `0.5` |
| `r?` | `number` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `texture:draw_quad(points, uvs?, r?, g?, b?, a?)`

Draw the texture on any four-sided shape (skew, perspective tricks, tiling).

`points = {x1,y1, x2,y2, x3,y3, x4,y4}` in order around the shape (e.g.
top-left, top-right, bottom-right, bottom-left) and `uvs` the matching
texture coordinates in `0..1` (default: the whole texture). UVs above `1`
tile the texture when its wrap is `"repeat"`.

| Parameter | Type | Description |
|---|---|---|
| `points` | `number[]` | 8 numbers |
| `uvs?` | `number[]` | 8 numbers |
| `r?` | `number` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `texture:get_size()`

Size in pixels (`nil, nil` after `destroy()`).

| Returns | Description |
|---|---|
| `integer` `width` |  |
| `integer` `height` |  |

#### `texture:get_width()`

Width in pixels (`0` after `destroy()`).

| Returns | Description |
|---|---|
| `integer` `width` |  |

#### `texture:get_height()`

Height in pixels (`0` after `destroy()`).

| Returns | Description |
|---|---|
| `integer` `height` |  |

#### `texture:set_filter(filter)`

Choose how the texture looks when scaled.

| Parameter | Type | Description |
|---|---|---|
| `filter` | `TextureFilter` |  |

#### `texture:set_wrap(wrap)`

Choose what UVs outside `0..1` show.

| Parameter | Type | Description |
|---|---|---|
| `wrap` | `TextureWrap` |  |

#### `texture:is_valid()`

`false` after `destroy()` or once every window it could be drawn in is gone.

| Returns | Description |
|---|---|
| `boolean` |  |

#### `texture:is_target()`

`true` for textures made with `pb.texture.create_target`.

| Returns | Description |
|---|---|
| `boolean` |  |

#### `texture:destroy()`

Free the GPU memory now instead of waiting for the garbage collector.

### TextureFilter

How a texture is sampled when drawn bigger or smaller than its size.

| Value | Meaning |
|---|---|
| `"nearest"` | sharp pixels, for pixel art (default) |
| `"linear"` | smooth |

### TextureWrap

What UVs outside `0..1` show (see `texture:draw_quad`).

| Value | Meaning |
|---|---|
| `"clamp"` | repeat the edge pixels (default) |
| `"repeat"` | tile the texture |
| `"mirror"` | tile it, mirroring every other copy |

## pb.time

Frame time, FPS and sleeping. Every function also accepts method-style
calls (`pb.time:get()`).

#### `pb.time.get()`

Get **total elapsed time** since the library was initialized.

| Returns | Description |
|---|---|
| `number` `time` | Time in seconds |

#### `pb.time.delta()`

Get the **delta time** (time elapsed since the last frame).

| Returns | Description |
|---|---|
| `number` `dt` | Delta time in seconds |

```lua
local dt = pb.time.delta()
player.x = player.x + speed * dt  -- frame-rate independent movement
```

#### `pb.time.update()`

Update the time system. Call **once per frame** at the start of the loop.

Must be called **before** `delta()` or `fps()` to get accurate values.

```lua
while not pb.window.should_close(window) do
    pb.time.update()
    local dt = pb.time.delta()
    -- ...
end
```

#### `pb.time.fps()`

Get the current **frames per second**.

Updates each frame based on `delta()`.

| Returns | Description |
|---|---|
| `number` `fps` | Current FPS |

#### `pb.time.sleep(seconds)`

Pause the whole program for `seconds`, without using the CPU.

Works before any window exists (it uses the system's monotonic clock). For
frame pacing prefer **VSync**: sleeping inside the loop delays input too.

| Parameter | Type | Description |
|---|---|---|
| `seconds` | `number` | Duration to sleep in seconds |

## pb.input

Keyboard, mouse and gamepad input

#### `pb.input.is_key_pressed(key)`

Check if a key is **currently held down**.

| Parameter | Type | Description |
|---|---|---|
| `key` | `integer` | Key constant (e.g. `pb.input.KEY_SPACE`) |

| Returns | Description |
|---|---|
| `boolean` `pressed` | `true` if the key is held down |

```lua
if pb.input.is_key_pressed(pb.input.KEY_W) then
    player.y = player.y - speed * dt
end
```

#### `pb.input.is_key_released(key)`

Check if a key is **not** pressed (released).

| Parameter | Type | Description |
|---|---|---|
| `key` | `integer` | Key constant (e.g. `pb.input.KEY_W`) |

| Returns | Description |
|---|---|
| `boolean` `released` | `true` if the key is not held down |

#### `pb.input.is_mouse_button_pressed(button)`

Check if a mouse button is **currently held down**.

| Parameter | Type | Description |
|---|---|---|
| `button` | `integer` | Mouse button constant (e.g. `pb.input.MOUSE_LEFT`) |

| Returns | Description |
|---|---|
| `boolean` `pressed` | `true` if the button is held down |

```lua
if pb.input.is_mouse_button_pressed(pb.input.MOUSE_LEFT) then
    -- shoot!
end
```

#### `pb.input.get_mouse_position()`

Get the **mouse cursor position** relative to the window.

| Returns | Description |
|---|---|
| `number` `x` | Cursor X position in pixels |
| `number` `y` | Cursor Y position in pixels |

```lua
local mx, my = pb.input.get_mouse_position()
```

#### `pb.input.set_mouse_position(x, y)`

Set the mouse cursor position within the window.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | X position in pixels |
| `y` | `number` | Y position in pixels |

#### `pb.input.set_cursor_visible(visible)`

Show or hide the mouse cursor.

| Parameter | Type | Description |
|---|---|---|
| `visible` | `boolean` | `true` to show the cursor, `false` to hide it |

#### `pb.input.set_cursor_locked(locked)`

Lock or unlock the mouse cursor (for **FPS-style** camera control).

When locked, the cursor is hidden and mouse movement reports raw deltas.

| Parameter | Type | Description |
|---|---|---|
| `locked` | `boolean` | `true` to lock (disable) the cursor, `false` to unlock |

#### `pb.input.is_key_just_pressed(key)`

`true` only in the frame the key went down (menus, jumping, toggles).

| Parameter | Type | Description |
|---|---|---|
| `key` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

```lua
if pb.input.is_key_just_pressed(pb.input.KEY_SPACE) then player:jump() end
```

#### `pb.input.is_key_just_released(key)`

`true` only in the frame the key went up.

| Parameter | Type | Description |
|---|---|---|
| `key` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.is_key_repeated(key)`

`true` when the key went down **or** the OS repeated it this frame (holding
a key in a text field / menu navigation).

| Parameter | Type | Description |
|---|---|---|
| `key` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.is_mouse_button_just_pressed(button)`

`true` only in the frame the mouse button went down.

| Parameter | Type | Description |
|---|---|---|
| `button` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.is_mouse_button_just_released(button)`

`true` only in the frame the mouse button went up.

| Parameter | Type | Description |
|---|---|---|
| `button` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.get_scroll()`

Mouse wheel / touchpad movement this frame (`dy > 0` = scrolled up).

| Returns | Description |
|---|---|
| `number` `dx` |  |
| `number` `dy` |  |

#### `pb.input.get_text()`

Text typed this frame, as UTF-8 (`""` if none). Respects the keyboard
layout, dead keys and IME, unlike key codes.

| Returns | Description |
|---|---|
| `string` `text` |  |

#### `pb.input.inject_key(key, down)`

Simulate a key event on the current window (tests, replays, virtual
controls). `down` may also be `"press"`, `"release"` or `"repeat"`.

| Parameter | Type | Description |
|---|---|---|
| `key` | `integer` |  |
| `down` | `boolean\|"press"\|"release"\|"repeat"` |  |

#### `pb.input.inject_mouse_button(button, down)`

Simulate a mouse button event.

| Parameter | Type | Description |
|---|---|---|
| `button` | `integer` |  |
| `down` | `boolean\|"press"\|"release"` |  |

#### `pb.input.inject_mouse_position(x, y)`

Simulate the mouse moving to (x, y) in window coordinates (until the real
mouse moves).

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` |  |
| `y` | `number` |  |

#### `pb.input.inject_scroll(dx, dy?)`

Simulate wheel movement.

| Parameter | Type | Description |
|---|---|---|
| `dx` | `number` |  |
| `dy?` | `number` |  |

#### `pb.input.inject_text(text)`

Simulate typed text (UTF-8).

| Parameter | Type | Description |
|---|---|---|
| `text` | `string` |  |

#### `pb.input.get_gamepads()`

Ids of the connected gamepads (joysticks with a known mapping).

| Returns | Description |
|---|---|
| `integer[]` `ids` |  |

#### `pb.input.is_gamepad_connected(id?)`

Check if a gamepad is connected

| Parameter | Type | Description |
|---|---|---|
| `id?` | `integer` | Gamepad id (default 1) |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.get_gamepad_name(id?)`

Gamepad name, or `nil`

| Parameter | Type | Description |
|---|---|---|
| `id?` | `integer` |  |

| Returns | Description |
|---|---|
| `string?` `name` |  |

#### `pb.input.get_gamepad_axis(id, axis)`

Axis value: sticks `-1..1` (y down is positive), triggers `-1..1`.
Returns `0` when the gamepad is not connected.

| Parameter | Type | Description |
|---|---|---|
| `id` | `integer` |  |
| `axis` | `integer` | `GAMEPAD_AXIS_*` |

| Returns | Description |
|---|---|
| `number` |  |

```lua
local x = pb.input.get_gamepad_axis(1, pb.input.GAMEPAD_AXIS_LEFT_X)
if math.abs(x) > 0.2 then player.x = player.x + x * speed * dt end
```

#### `pb.input.is_gamepad_button_pressed(id, button)`

Gamepad buttons

| Parameter | Type | Description |
|---|---|---|
| `id` | `integer` |  |
| `button` | `integer` | `GAMEPAD_*` |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.is_gamepad_button_just_pressed(id, button)`

`true` only in the frame the button went down.

| Parameter | Type | Description |
|---|---|---|
| `id` | `integer` |  |
| `button` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.input.is_gamepad_button_just_released(id, button)`

`true` only in the frame the button went up.

| Parameter | Type | Description |
|---|---|---|
| `id` | `integer` |  |
| `button` | `integer` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

**Key constants (GLFW key codes)**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_SPACE` | `32` | Space key |
| `pb.input.KEY_ESCAPE` | `256` | Escape key |
| `pb.input.KEY_ENTER` | `257` | Enter/Return key |
| `pb.input.KEY_TAB` | `258` | Tab key |
| `pb.input.KEY_BACKSPACE` | `259` | Backspace key |

**Arrow keys**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_UP` | `265` | Up arrow |
| `pb.input.KEY_DOWN` | `264` | Down arrow |
| `pb.input.KEY_LEFT` | `263` | Left arrow |
| `pb.input.KEY_RIGHT` | `262` | Right arrow |

**Letter keys (A-Z)**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_A` | `65` |  |
| `pb.input.KEY_B` | `66` |  |
| `pb.input.KEY_C` | `67` |  |
| `pb.input.KEY_D` | `68` |  |
| `pb.input.KEY_E` | `69` |  |
| `pb.input.KEY_F` | `70` |  |
| `pb.input.KEY_G` | `71` |  |
| `pb.input.KEY_H` | `72` |  |
| `pb.input.KEY_I` | `73` |  |
| `pb.input.KEY_J` | `74` |  |
| `pb.input.KEY_K` | `75` |  |
| `pb.input.KEY_L` | `76` |  |
| `pb.input.KEY_M` | `77` |  |
| `pb.input.KEY_N` | `78` |  |
| `pb.input.KEY_O` | `79` |  |
| `pb.input.KEY_P` | `80` |  |
| `pb.input.KEY_Q` | `81` |  |
| `pb.input.KEY_R` | `82` |  |
| `pb.input.KEY_S` | `83` |  |
| `pb.input.KEY_T` | `84` |  |
| `pb.input.KEY_U` | `85` |  |
| `pb.input.KEY_V` | `86` |  |
| `pb.input.KEY_W` | `87` |  |
| `pb.input.KEY_X` | `88` |  |
| `pb.input.KEY_Y` | `89` |  |
| `pb.input.KEY_Z` | `90` |  |

**Number keys (0-9)**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_0` | `48` |  |
| `pb.input.KEY_1` | `49` |  |
| `pb.input.KEY_2` | `50` |  |
| `pb.input.KEY_3` | `51` |  |
| `pb.input.KEY_4` | `52` |  |
| `pb.input.KEY_5` | `53` |  |
| `pb.input.KEY_6` | `54` |  |
| `pb.input.KEY_7` | `55` |  |
| `pb.input.KEY_8` | `56` |  |
| `pb.input.KEY_9` | `57` |  |

**Function keys (F1-F12)**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_F1` | `290` |  |
| `pb.input.KEY_F2` | `291` |  |
| `pb.input.KEY_F3` | `292` |  |
| `pb.input.KEY_F4` | `293` |  |
| `pb.input.KEY_F5` | `294` |  |
| `pb.input.KEY_F6` | `295` |  |
| `pb.input.KEY_F7` | `296` |  |
| `pb.input.KEY_F8` | `297` |  |
| `pb.input.KEY_F9` | `298` |  |
| `pb.input.KEY_F10` | `299` |  |
| `pb.input.KEY_F11` | `300` |  |
| `pb.input.KEY_F12` | `301` |  |

**Editing / navigation keys**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_DELETE` | `261` |  |
| `pb.input.KEY_INSERT` | `260` |  |
| `pb.input.KEY_HOME` | `268` |  |
| `pb.input.KEY_END` | `269` |  |
| `pb.input.KEY_PAGE_UP` | `266` |  |
| `pb.input.KEY_PAGE_DOWN` | `267` |  |
| `pb.input.KEY_KP_ENTER` | `335` | Keypad Enter |
| `pb.input.KEY_LEFT_SUPER` | `343` | Left Windows/Command key |
| `pb.input.KEY_RIGHT_SUPER` | `347` | Right Windows/Command key |

**Modifier keys**

| Name | Value | Description |
|---|---|---|
| `pb.input.KEY_LEFT_SHIFT` | `340` | Left Shift |
| `pb.input.KEY_RIGHT_SHIFT` | `344` | Right Shift |
| `pb.input.KEY_LEFT_CTRL` | `341` | Left Control |
| `pb.input.KEY_RIGHT_CTRL` | `345` | Right Control |
| `pb.input.KEY_LEFT_ALT` | `342` | Left Alt |
| `pb.input.KEY_RIGHT_ALT` | `346` | Right Alt |

**Mouse button constants**

| Name | Value | Description |
|---|---|---|
| `pb.input.MOUSE_LEFT` | `0` | Left mouse button |
| `pb.input.MOUSE_RIGHT` | `1` | Right mouse button |
| `pb.input.MOUSE_MIDDLE` | `2` | Middle mouse button |
| `pb.input.MOUSE_4` | `3` | Extra mouse button (back) |
| `pb.input.MOUSE_5` | `4` | Extra mouse button (forward) |

**Gamepad buttons (Xbox names; PlayStation aliases)**

| Name | Value | Description |
|---|---|---|
| `pb.input.GAMEPAD_A` | `0` |  |
| `pb.input.GAMEPAD_B` | `1` |  |
| `pb.input.GAMEPAD_X` | `2` |  |
| `pb.input.GAMEPAD_Y` | `3` |  |
| `pb.input.GAMEPAD_CROSS` | `0` |  |
| `pb.input.GAMEPAD_CIRCLE` | `1` |  |
| `pb.input.GAMEPAD_SQUARE` | `2` |  |
| `pb.input.GAMEPAD_TRIANGLE` | `3` |  |
| `pb.input.GAMEPAD_LEFT_BUMPER` | `4` |  |
| `pb.input.GAMEPAD_RIGHT_BUMPER` | `5` |  |
| `pb.input.GAMEPAD_BACK` | `6` |  |
| `pb.input.GAMEPAD_START` | `7` |  |
| `pb.input.GAMEPAD_GUIDE` | `8` |  |
| `pb.input.GAMEPAD_LEFT_THUMB` | `9` |  |
| `pb.input.GAMEPAD_RIGHT_THUMB` | `10` |  |
| `pb.input.GAMEPAD_DPAD_UP` | `11` |  |
| `pb.input.GAMEPAD_DPAD_RIGHT` | `12` |  |
| `pb.input.GAMEPAD_DPAD_DOWN` | `13` |  |
| `pb.input.GAMEPAD_DPAD_LEFT` | `14` |  |

**Gamepad axes (sticks -1..1, triggers -1 released .. 1 fully pressed)**

| Name | Value | Description |
|---|---|---|
| `pb.input.GAMEPAD_AXIS_LEFT_X` | `0` |  |
| `pb.input.GAMEPAD_AXIS_LEFT_Y` | `1` |  |
| `pb.input.GAMEPAD_AXIS_RIGHT_X` | `2` |  |
| `pb.input.GAMEPAD_AXIS_RIGHT_Y` | `3` |  |
| `pb.input.GAMEPAD_AXIS_LEFT_TRIGGER` | `4` |  |
| `pb.input.GAMEPAD_AXIS_RIGHT_TRIGGER` | `5` |  |

## pb.audio

Audio loading and playback module

#### `pb.audio.load(filepath, options?)`

Load an audio file (**WAV**, **MP3**, **FLAC**).

Returns `nil, error_string` on failure (does **not** throw).

| Parameter | Type | Description |
|---|---|---|
| `filepath` | `string` | Path to the audio file |
| `options?` | `AudioLoadOptions` | `{ stream = true, group = music_group }` |

| Returns | Description |
|---|---|
| `Sound?` `sound` | The loaded sound, or `nil` on failure |
| `string?` `error` | Error message if loading failed |

```lua
local music, err = pb.audio.load("background.mp3")
if music then
    music:set_looping(true)
    music:play()
end
```

#### `pb.audio.new_group()`

Create a mixing group with its own volume and pause/resume.

| Returns | Description |
|---|---|
| `SoundGroup?` `group` |  |
| `string?` `error` |  |

```lua
local music = pb.audio.new_group()
local song = pb.audio.load("theme.mp3", { stream = true, group = music })
music:set_volume(0.4)
```

#### `pb.audio.set_master_volume(volume)`

Set the **master volume** (affects all sounds globally).

| Parameter | Type | Description |
|---|---|---|
| `volume` | `number` | Master volume (`0.0` = silent, `1.0` = normal, `>1.0` = amplified) |

```lua
pb.audio.set_master_volume(0.3)  -- 30% volume
```

#### `pb.audio.get_master_volume()`

Get the current **master volume**.

| Returns | Description |
|---|---|
| `number` `volume` | Current master volume |

#### `pb.audio.shutdown()`

Shut down the audio engine and release **all** audio resources.

Live sounds and groups become inert; the engine starts again on the next
`load`.

### Sound

A loaded sound or music (userdata), made with `pb.audio.load()`.

Freed by the **garbage collector** or by `destroy()`. `tostring(sound)`
shows its length and whether it is playing.

```lua
local sfx = pb.audio.load("jump.wav")
sfx:play()
sfx:set_volume(0.5)
```

#### `sound:play()`

Play the sound from the beginning

#### `sound:stop()`

Stop playback and rewind to start

#### `sound:pause()`

Pause playback at the current position

#### `sound:resume()`

Resume playback from where it was paused

#### `sound:is_playing()`

Check if the sound is currently playing

| Returns | Description |
|---|---|
| `boolean` |  |

#### `sound:set_looping(loop)`

Enable or disable looping

| Parameter | Type | Description |
|---|---|---|
| `loop` | `boolean` |  |

#### `sound:is_looping()`

Check if looping is enabled

| Returns | Description |
|---|---|
| `boolean` |  |

#### `sound:set_volume(volume)`

Set volume (`0.0` = silent, `1.0` = normal, `>1.0` = amplified)

| Parameter | Type | Description |
|---|---|---|
| `volume` | `number` |  |

#### `sound:get_volume()`

Get current volume

| Returns | Description |
|---|---|
| `number` |  |

#### `sound:set_pitch(pitch)`

Set pitch/speed (`1.0` = normal, `0.5` = half, `2.0` = double)

| Parameter | Type | Description |
|---|---|---|
| `pitch` | `number` |  |

#### `sound:get_pitch()`

Get current pitch

| Returns | Description |
|---|---|
| `number` |  |

#### `sound:set_pan(pan)`

Stereo position: `-1` left, `0` center, `1` right

| Parameter | Type | Description |
|---|---|---|
| `pan` | `number` |  |

#### `sound:get_pan()`

Current stereo position

| Returns | Description |
|---|---|
| `number` |  |

#### `sound:get_duration()`

Length in seconds (`0` if unknown)

| Returns | Description |
|---|---|
| `number` |  |

#### `sound:get_position()`

Playback position in seconds

| Returns | Description |
|---|---|
| `number` |  |

#### `sound:seek(seconds)`

Jump to a position

| Parameter | Type | Description |
|---|---|---|
| `seconds` | `number` |  |

| Returns | Description |
|---|---|
| `boolean` |  |

#### `sound:is_streamed()`

`true` if loaded with `{ stream = true }`

| Returns | Description |
|---|---|
| `boolean` |  |

#### `sound:destroy()`

Destroy the sound and free resources

### SoundGroup

A mixing group (e.g. music, sfx) made with `pb.audio.new_group()`: its volume
and pause apply to every sound loaded with `{ group = group }`.
`tostring(group)` shows its volume and how many sounds use it.

#### `group:set_volume(volume)`

Set the volume of every sound in the group (multiplies each sound's own volume).

| Parameter | Type | Description |
|---|---|---|
| `volume` | `number` | `0` silent, `1` normal |

#### `group:get_volume()`

The group volume.

| Returns | Description |
|---|---|
| `number` `volume` |  |

#### `group:pause()`

Pause every sound in the group (e.g. the game sounds while a menu is open).

#### `group:resume()`

Resume the sounds paused by `pause()`.

#### `group:is_paused()`

`true` between `pause()` and `resume()`.

| Returns | Description |
|---|---|
| `boolean` |  |

#### `group:destroy()`

Free the group. Fails while sounds still use it: destroy those first.

| Returns | Description |
|---|---|
| `true\|nil` `ok` |  |
| `string?` `error` |  |

### AudioLoadOptions

| Field | Type | Description |
|---|---|---|
| `stream?` | `boolean` | Decode from disk while playing (long music) instead of loading it all |
| `group?` | `SoundGroup` | Route the sound through this group |

## pb.text

Text rendering and font module

#### `pb.text.load(filepath, size?)`

Load a **TrueType** font file (`.ttf`) at a given pixel size.

Returns `nil, error_string` on failure (does **not** throw).

| Parameter | Type | Description |
|---|---|---|
| `filepath` | `string` | Path to the `.ttf` font file |
| `size?` | `number` | Font size in pixels (default: `24`) |

| Returns | Description |
|---|---|
| `Font?` `font` | The loaded font, or `nil` on failure |
| `string?` `error` | Error message if loading failed |

```lua
local font = pb.text.load("/usr/share/fonts/noto/NotoSans-Regular.ttf", 20)
```

#### `pb.text.flush()`

Flush pending text draws to the GPU.

Normally handled automatically by batch switching.

### Font

Opaque font handle (userdata). Loaded via `pb.text.load()`.

Automatically freed by **garbage collection**, or manually via `:destroy()`.

```lua
local font = pb.text.load("fonts/NotoSans.ttf", 24)
font:draw("Hello!", 10, 10, 1.0, 1.0, 1.0, 1.0)
local w, h = font:measure("Hello!")
```

#### `font:draw(text, x, y, r, g?, b?, a?)`

Draw text at position with color

| Parameter | Type | Description |
|---|---|---|
| `text` | `string` |  |
| `x` | `number` |  |
| `y` | `number` |  |
| `r` | `number\|Color` |  |
| `g?` | `number` |  |
| `b?` | `number` |  |
| `a?` | `number` |  |

#### `font:measure(text)`

Measure text width and height without drawing

| Parameter | Type | Description |
|---|---|---|
| `text` | `string` |  |

| Returns | Description |
|---|---|
| `number` |  |
| `number` |  |

#### `font:set_size(size)`

Change font size (re-rasterizes the glyph atlas)

| Parameter | Type | Description |
|---|---|---|
| `size` | `number` |  |

#### `font:get_size()`

Get current font size in pixels

| Returns | Description |
|---|---|
| `number` |  |

#### `font:get_line_height()`

Get line height in pixels

| Returns | Description |
|---|---|
| `number` |  |

#### `font:destroy()`

Destroy font and free resources

## pb.camera

2D camera module

#### `pb.camera.set_position(x, y)`

Set the **camera position** (world offset).

At `(0, 0)` the view is identical to no camera.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | X position in world space |
| `y` | `number` | Y position in world space |

```lua
pb.camera.set_position(player.x - W/2, player.y - H/2)
```

#### `pb.camera.get_position()`

Get the current camera position.

| Returns | Description |
|---|---|
| `number` `x` | X position |
| `number` `y` | Y position |

#### `pb.camera.move(dx, dy)`

Move the camera by a **delta** offset.

| Parameter | Type | Description |
|---|---|---|
| `dx` | `number` | Delta X |
| `dy` | `number` | Delta Y |

```lua
pb.camera.move(dx * dt, dy * dt)  -- smooth following
```

#### `pb.camera.set_zoom(zoom)`

Set camera **zoom** level.

Values `> 1.0` zoom in, `< 1.0` zoom out. Zoom is applied around
the screen center.

| Parameter | Type | Description |
|---|---|---|
| `zoom` | `number` | Zoom level (must be `> 0`) |

```lua
pb.camera.set_zoom(2.0)  -- 2x zoom in
```

#### `pb.camera.get_zoom()`

Get the current camera zoom level.

| Returns | Description |
|---|---|
| `number` `zoom` | Current zoom level |

#### `pb.camera.set_rotation(angle)`

Set camera **rotation** in degrees.

Rotation is applied around the screen center.

| Parameter | Type | Description |
|---|---|---|
| `angle` | `number` | Rotation angle in degrees |

#### `pb.camera.get_rotation()`

Get camera rotation in degrees.

| Returns | Description |
|---|---|
| `number` `angle` | Current rotation angle |

#### `pb.camera.look_at(x, y, screen_width, screen_height)`

Center the camera on a **world point**.

Sets the position so that `(x, y)` appears at screen center.

| Parameter | Type | Description |
|---|---|---|
| `x` | `number` | World X to center on |
| `y` | `number` | World Y to center on |
| `screen_width` | `integer` | Screen width in pixels |
| `screen_height` | `integer` | Screen height in pixels |

```lua
pb.camera.look_at(player.x, player.y, W, H)
```

#### `pb.camera.reset()`

**Reset** camera to defaults: `position=(0,0)`, `zoom=1`, `rotation=0`.

#### `pb.camera.screen_to_world(sx, sy)`

Convert **screen** coordinates to **world** coordinates.

Uses the last screen size from `renderer.begin()`.

| Parameter | Type | Description |
|---|---|---|
| `sx` | `number` | Screen X coordinate |
| `sy` | `number` | Screen Y coordinate |

| Returns | Description |
|---|---|
| `number` `wx` | World X coordinate |
| `number` `wy` | World Y coordinate |

```lua
local mx, my = pb.input.get_mouse_position()
local wx, wy = pb.camera.screen_to_world(mx, my)
```

#### `pb.camera.world_to_screen(wx, wy)`

Convert **world** coordinates to **screen** coordinates.

Uses the last screen size from `renderer.begin()`.

| Parameter | Type | Description |
|---|---|---|
| `wx` | `number` | World X coordinate |
| `wy` | `number` | World Y coordinate |

| Returns | Description |
|---|---|
| `number` `sx` | Screen X coordinate |
| `number` `sy` | Screen Y coordinate |

## pb.shader

Custom shader module

#### `pb.shader.create(vertex_src, fragment_src)`

Create a shader program from **GLSL source strings**.

Returns `nil, error_string` on compilation or linking failure; the error
includes the GLSL compiler/linker log (e.g.
`"fragment shader compilation failed: 0:3(1): error: ..."`).
Requires a window (OpenGL context).

| Parameter | Type | Description |
|---|---|---|
| `vertex_src` | `string` | GLSL vertex shader source code |
| `fragment_src` | `string` | GLSL fragment shader source code |

| Returns | Description |
|---|---|
| `Shader?` `shader` | The compiled shader program, or `nil` on failure |
| `string?` `error` | Error message if compilation/linking failed |

```lua
local shader, err = pb.shader.create(vertex_src, fragment_src)
if not shader then print("Shader error: " .. err) end
```

#### `pb.shader.load(vertex_path, fragment_path)`

Load a shader program from **files** on disk.

| Parameter | Type | Description |
|---|---|---|
| `vertex_path` | `string` | Path to the vertex shader file |
| `fragment_path` | `string` | Path to the fragment shader file |

| Returns | Description |
|---|---|
| `Shader?` `shader` | The compiled shader program, or `nil` on failure |
| `string?` `error` | Error message if loading/compilation failed |

```lua
local shader = pb.shader.load("shaders/vert.glsl", "shaders/frag.glsl")
```

#### `pb.shader.unuse()`

Deactivate the custom shader and return to the **built-in shaders**
(pending batches are drawn with the custom shader first).

### Shader

Opaque shader program handle (userdata).

```lua
local shader = pb.shader.create(vert_src, frag_src)
shader:use()
shader:set_float("u_time", pb.time.get())
shader:unuse()
```

#### `shader:use()`

Draw primitives and textures with this shader until `unuse()` (flushes pending batches). Primitives: `0: vec2 aPos`, `1: vec4 aColor`; textures: `0: vec2 aPos`, `1: vec2 aTexCoord`, `2: vec4 aColor`. `projection`, `pointSize` and `textureSampler` uniforms are filled in when declared.

#### `shader:unuse()`

Return to the built-in shaders (flushes pending batches)

#### `shader:set_int(name, value)`

Set an `int` uniform

| Parameter | Type | Description |
|---|---|---|
| `name` | `string` |  |
| `value` | `integer` |  |

#### `shader:set_float(name, value)`

Set a `float` uniform

| Parameter | Type | Description |
|---|---|---|
| `name` | `string` |  |
| `value` | `number` |  |

#### `shader:set_vec2(name, x, y)`

Set a `vec2` uniform

| Parameter | Type | Description |
|---|---|---|
| `name` | `string` |  |
| `x` | `number` |  |
| `y` | `number` |  |

#### `shader:set_vec3(name, x, y, z)`

Set a `vec3` uniform

| Parameter | Type | Description |
|---|---|---|
| `name` | `string` |  |
| `x` | `number` |  |
| `y` | `number` |  |
| `z` | `number` |  |

#### `shader:set_vec4(name, x, y, z, w)`

Set a `vec4` uniform

| Parameter | Type | Description |
|---|---|---|
| `name` | `string` |  |
| `x` | `number` |  |
| `y` | `number` |  |
| `z` | `number` |  |
| `w` | `number` |  |

#### `shader:set_mat4(name, matrix)`

Set a `mat4` uniform (16 floats, column-major)

| Parameter | Type | Description |
|---|---|---|
| `name` | `string` |  |
| `matrix` | `number[]` |  |

#### `shader:get_id()`

Get the OpenGL program ID

| Returns | Description |
|---|---|
| `integer` |  |

#### `shader:is_valid()`

`false` after destroy() or once every window it could be used in is gone

| Returns | Description |
|---|---|
| `boolean` |  |

#### `shader:reload()`

Rebuild a shader made with `shader.load` from its files. On a compile error the old program stays in use

| Returns | Description |
|---|---|
| `true\|nil` |  |
| `string?` |  |

#### `shader:reload_if_changed()`

`true` if its files changed and it was rebuilt, `false` if unchanged, `nil, err` if the edit does not compile (reported once per change)

| Returns | Description |
|---|---|
| `boolean\|nil` |  |
| `string?` |  |

#### `shader:destroy()`

Destroy the shader and free GPU resources

## pb.math

Vectors of any size (`vec`) and matrices of any size (`mat`), with the `+ - * /`
operators between matrices, vectors and numbers.

- A **vector** is a Lua list `{c1, c2, ..., cN}`; `v.x`, `v.y`, `v.z`, `v.w`
  read and write components 1 to 4, and `#v` is its size.
- A **matrix** is **one flat list** of `rows * cols` numbers in row-major order
  (element `(i, j)` is `m[(i - 1) * m.cols + j]`), with the fields `rows` and `cols`.

| Expression | Result |
|---|---|
| `a + b`, `a - b` | element by element (same size), or every element with a number |
| `vec * vec`, `vec / vec` | element by element |
| `mat * mat` | matrix product (`a.cols == b.rows`) |
| `mat * vec` | the vector as a column: vector of `mat.rows` components |
| `vec * mat` | the vector as a row: vector of `mat.cols` components |
| `x * n`, `n * x`, `x / n` | every element times / divided by the number |
| `-x` | every element negated |
| `a == b` | same kind, same size, same elements |

The functions `add`, `sub`, `mul` and `div` do the same as the operators and
also accept plain lists (`{1, 2}`) and `{x=, y=}` tables as vectors.

#### `pb.math.lerp(a, b, t)`

**Linear interpolation** between two values: `a + (b - a) * t`.

Works with numbers, vectors and matrices (`a` and `b` of the same size).

| Parameter | Type | Description |
|---|---|---|
| `a` | `MathValue\|VecLike` | Start value |
| `b` | `MathValue\|VecLike` | End value |
| `t` | `number` | Interpolation factor (`0.0` = a, `1.0` = b) |

| Returns | Description |
|---|---|
| `MathValue` `result` | Interpolated value |

```lua
local mid = pb.math.lerp(0, 100, 0.5)  -- 50
local p = pb.math.lerp(pb.math.vec(0, 0), pb.math.vec(10, 20), 0.5)  -- Vec(5, 10)
```

#### `pb.math.clamp(value, min, max)`

**Clamp** a value between `min` and `max`.

| Parameter | Type | Description |
|---|---|---|
| `value` | `number` | Value to clamp |
| `min` | `number` | Minimum bound |
| `max` | `number` | Maximum bound |

| Returns | Description |
|---|---|
| `number` `result` | Clamped value |

```lua
local hp = pb.math.clamp(hp - damage, 0, max_hp)
```

#### `pb.math.radians(degrees)`

Convert **degrees** to **radians**.

| Parameter | Type | Description |
|---|---|---|
| `degrees` | `number` | Angle in degrees |

| Returns | Description |
|---|---|
| `number` `radians` | Angle in radians |

#### `pb.math.degrees(radians)`

Convert **radians** to **degrees**.

| Parameter | Type | Description |
|---|---|---|
| `radians` | `number` | Angle in radians |

| Returns | Description |
|---|---|
| `number` `degrees` | Angle in degrees |

#### `pb.math.vec(...)`

Create a **vector** of any size: one component per argument, or a copy of a
list (`{1, 2, 3}`), of another vector or of a `{x=, y=, z=, w=}` table.

| Parameter | Type | Description |
|---|---|---|
| `...` | `number` | The components (at least one) |

| Returns | Description |
|---|---|
| `Vec` `vec` | The vector |

Also: `fun(list: PudimBasicsGl.VecLike): PudimBasicsGl.Vec`

```lua
local pos = pb.math.vec(100, 200)       -- 2D
local color = pb.math.vec(1, 0.5, 0, 1) -- 4D
local big = pb.math.vec({1, 2, 3, 4, 5, 6})
print(pos.x, pos.y, #big)
```

#### `pb.math.mat(rows, cols, ...)`

Create a **matrix** of `rows` x `cols`. The values come in row-major order,
either as numbers after `cols` or as one flat list; without values the matrix
is filled with zeros. The matrix is a single flat list, not a list of lists.

| Parameter | Type | Description |
|---|---|---|
| `rows` | `integer` | Number of rows |
| `cols` | `integer` | Number of columns |
| `...` | `number` | `rows * cols` values, row by row (optional: zeros) |

| Returns | Description |
|---|---|
| `Mat` `mat` | The matrix |

Also: `fun(rows: integer, cols: integer, values: number[]): PudimBasicsGl.Mat`

```lua
local A = pb.math.mat(2, 2, 1, 2,
                            3, 4)
local B = pb.math.mat(2, 3, {1, 2, 3, 4, 5, 6})
local Z = pb.math.mat(3, 3)             -- zeros
print(A * B)                            -- Mat2x3(9, 12, 15; 19, 26, 33)
```

#### `pb.math.identity(n)`

Create the **identity matrix** of `n` x `n`.

| Parameter | Type | Description |
|---|---|---|
| `n` | `integer` | Size |

| Returns | Description |
|---|---|
| `Mat` `mat` | The identity matrix |

#### `pb.math.add(a, b)`

**Add** element by element: two vectors (same size), two matrices (same size),
or a vector/matrix and a number (added to every element). Same as `a + b`.

| Parameter | Type | Description |
|---|---|---|
| `a` | `MathValue\|VecLike` | First operand |
| `b` | `MathValue\|VecLike` | Second operand |

| Returns | Description |
|---|---|
| `MathValue` `result` | Sum |

```lua
local v = pb.math.add({1, 2}, {3, 4})  -- Vec(4, 6)
```

#### `pb.math.sub(a, b)`

**Subtract** element by element, with the same rules as `add`. Same as `a - b`.

| Parameter | Type | Description |
|---|---|---|
| `a` | `MathValue\|VecLike` | First operand |
| `b` | `MathValue\|VecLike` | Second operand |

| Returns | Description |
|---|---|
| `MathValue` `result` | Difference |

#### `pb.math.mul(a, b)`

**Multiply**. Same as `a * b`:

- matrix x matrix: matrix product (`a.cols == b.rows`)
- matrix x vector: the vector is a column; returns a vector of `a.rows` components
- vector x matrix: the vector is a row; returns a vector of `b.cols` components
- with a number: every element times the number
- vector x vector: element by element

| Parameter | Type | Description |
|---|---|---|
| `a` | `MathValue\|VecLike` | First operand |
| `b` | `MathValue\|VecLike` | Second operand |

| Returns | Description |
|---|---|
| `MathValue` `result` | Product |

```lua
local R = pb.math.mat(2, 2, 0, -1,
                            1,  0)        -- 90° rotation
local p = R * pb.math.vec(1, 0)          -- Vec(0, 1)
local doubled = pb.math.mul(velocity, 2)
```

#### `pb.math.div(a, b)`

**Divide** element by element, with the same rules as `add`. Same as `a / b`.
To "divide" by a matrix, multiply by its `inverse`.

| Parameter | Type | Description |
|---|---|---|
| `a` | `MathValue\|VecLike` | First operand |
| `b` | `MathValue\|VecLike` | Second operand |

| Returns | Description |
|---|---|
| `MathValue` `result` | Quotient |

#### `pb.math.dot(a, b)`

Compute the **dot product** of two vectors of the same size.

| Parameter | Type | Description |
|---|---|---|
| `a` | `VecLike` | First vector |
| `b` | `VecLike` | Second vector |

| Returns | Description |
|---|---|
| `number` `result` | Dot product |

#### `pb.math.cross(a, b)`

**Cross product**. For 3D vectors returns a vector; for 2D vectors returns the
`z` of the 3D product (`a.x * b.y - a.y * b.x`), handy to know which side a
point is on.

| Parameter | Type | Description |
|---|---|---|
| `a` | `VecLike` | First vector |
| `b` | `VecLike` | Second vector |

| Returns | Description |
|---|---|
| `Vec\|number` `result` | Cross product |

#### `pb.math.length(v)`

Get the **length** (Euclidean norm) of a vector.

| Parameter | Type | Description |
|---|---|---|
| `v` | `VecLike` | Vector |

| Returns | Description |
|---|---|
| `number` `length` | Vector length |

#### `pb.math.normalize(v)`

**Normalize** a vector (make it unit length).

Returns a zero vector if the input length is `~0`.

| Parameter | Type | Description |
|---|---|---|
| `v` | `VecLike` | Vector to normalize |

| Returns | Description |
|---|---|
| `Vec` `result` | Normalized vector |

#### `pb.math.distance(a, b)`

**Distance** between two vectors of the same size (`length(a - b)`).

| Parameter | Type | Description |
|---|---|---|
| `a` | `VecLike` | First point |
| `b` | `VecLike` | Second point |

| Returns | Description |
|---|---|
| `number` `distance` | Distance |

#### `pb.math.transpose(m)`

**Transpose** a matrix: `rows` x `cols` becomes `cols` x `rows`.

| Parameter | Type | Description |
|---|---|---|
| `m` | `Mat` | Matrix |

| Returns | Description |
|---|---|
| `Mat` `result` | Transposed matrix |

#### `pb.math.determinant(m)`

**Determinant** of a square matrix of any size.

| Parameter | Type | Description |
|---|---|---|
| `m` | `Mat` | Square matrix |

| Returns | Description |
|---|---|
| `number` `det` | The determinant |

#### `pb.math.inverse(m)`

**Inverse** of a square matrix of any size. Returns `nil, "matrix is singular"` when there is none.

| Parameter | Type | Description |
|---|---|---|
| `m` | `Mat` | Square matrix |

| Returns | Description |
|---|---|
| `Mat?` `result` | The inverse |
| `string?` `error` | Error message if the matrix is singular |

```lua
local inv, err = pb.math.inverse(M)
if inv then print(M * inv) end  -- identity
```

#### `pb.math.vec2(x?, y?)`

> **Deprecated:** Use `pb.math.vec(x, y)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y)`.

| Parameter | Type | Description |
|---|---|---|
| `x?` | `number` | X component (default `0`) |
| `y?` | `number` | Y component (default `0`) |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec3(x?, y?, z?)`

> **Deprecated:** Use `pb.math.vec(x, y, z)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y, z)`.

| Parameter | Type | Description |
|---|---|---|
| `x?` | `number` | X component (default `0`) |
| `y?` | `number` | Y component (default `0`) |
| `z?` | `number` | Z component (default `0`) |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec4(x?, y?, z?, w?)`

> **Deprecated:** Use `pb.math.vec(x, y, z, w)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y, z, w)`.

| Parameter | Type | Description |
|---|---|---|
| `x?` | `number` | X component (default `0`) |
| `y?` | `number` | Y component (default `0`) |
| `z?` | `number` | Z component (default `0`) |
| `w?` | `number` | W component (default `0`) |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec_add(v1, v2)`

> **Deprecated:** Use `a + b` or `pb.math.add(a, b)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `a + b` or `pb.math.add(a, b)`.

| Parameter | Type | Description |
|---|---|---|
| `v1` | `VecLike` | First vector |
| `v2` | `VecLike` | Second vector |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec_sub(v1, v2)`

> **Deprecated:** Use `a - b` or `pb.math.sub(a, b)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `a - b` or `pb.math.sub(a, b)`.

| Parameter | Type | Description |
|---|---|---|
| `v1` | `VecLike` | First vector |
| `v2` | `VecLike` | Second vector |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec_scale(v, scalar)`

> **Deprecated:** Use `v * scalar` or `pb.math.mul(v, scalar)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `v * scalar` or `pb.math.mul(v, scalar)`.

| Parameter | Type | Description |
|---|---|---|
| `v` | `VecLike` | Vector |
| `scalar` | `number` | Scale factor |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec_length(v)`

> **Deprecated:** Use `pb.math.length(v)` or `v:length()`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.length(v)` or `v:length()`.

| Parameter | Type | Description |
|---|---|---|
| `v` | `VecLike` | Vector |

| Returns | Description |
|---|---|
| `number` `result` |  |

#### `pb.math.vec_normalize(v)`

> **Deprecated:** Use `pb.math.normalize(v)` or `v:normalize()`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.normalize(v)` or `v:normalize()`.

| Parameter | Type | Description |
|---|---|---|
| `v` | `VecLike` | Vector |

| Returns | Description |
|---|---|
| `Vec` `result` |  |

#### `pb.math.vec_dot(v1, v2)`

> **Deprecated:** Use `pb.math.dot(a, b)` or `a:dot(b)`.

Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.dot(a, b)` or `a:dot(b)`.

| Parameter | Type | Description |
|---|---|---|
| `v1` | `VecLike` | First vector |
| `v2` | `VecLike` | Second vector |

| Returns | Description |
|---|---|
| `number` `result` |  |

| Name | Value | Description |
|---|---|---|
| `pb.math.PI` | `3.1415926535897931` | π |
| `pb.math.TAU` | `6.2831853071795862` | 2π, a full turn in radians |
| `pb.math.HALF_PI` | `1.5707963267948966` | π/2, a quarter turn |

### Vec

A vector of N components: a Lua list `{c1, ..., cN}` with a metatable.
`v.x`, `v.y`, `v.z`, `v.w` are components 1 to 4; `#v` is the size.

```lua
local v = pb.math.vec(1, 2, 3)
print(v.x, v[3], #v)          -- 1.0  3.0  3
local w = (v + pb.math.vec(1, 1, 1)) * 2
print(w)                      -- Vec(4, 6, 8)
```

| Field | Type | Description |
|---|---|---|
| `[integer]` | `number` | Component i |
| `x` | `number` | Component 1 |
| `y` | `number` | Component 2 |
| `z` | `number` | Component 3 (nil if the vector has fewer) |
| `w` | `number` | Component 4 (nil if the vector has fewer) |

| Operator | Operand | Result |
|---|---|---|
| `add` | `Vec\|number` | `Vec` |
| `sub` | `Vec\|number` | `Vec` |
| `mul` | `Mat` | `Vec` |
| `mul` | `Vec\|number` | `Vec` |
| `div` | `Vec\|number` | `Vec` |
| `unm` |  | `Vec` |

#### `v:dot(other)`

Same as `pb.math.dot(v, other)`.

| Parameter | Type | Description |
|---|---|---|
| `other` | `VecLike` | Vector of the same size |

| Returns | Description |
|---|---|
| `number` `result` | Dot product |

#### `v:cross(other)`

Same as `pb.math.cross(v, other)`.

| Parameter | Type | Description |
|---|---|---|
| `other` | `VecLike` | Vector of the same size |

| Returns | Description |
|---|---|
| `Vec\|number` `result` | 3D: a vector; 2D: the z of the 3D product |

#### `v:length()`

Same as `pb.math.length(v)`.

| Returns | Description |
|---|---|
| `number` `length` | Vector length |

#### `v:normalize()`

Same as `pb.math.normalize(v)`.

| Returns | Description |
|---|---|
| `Vec` `result` | Normalized vector |

#### `v:distance(other)`

Same as `pb.math.distance(v, other)`.

| Parameter | Type | Description |
|---|---|---|
| `other` | `VecLike` | Vector of the same size |

| Returns | Description |
|---|---|
| `number` `distance` | Length of `v - other` |

#### `v:lerp(other, t)`

Same as `pb.math.lerp(v, other, t)`.

| Parameter | Type | Description |
|---|---|---|
| `other` | `VecLike` | Target vector |
| `t` | `number` | Interpolation factor |

| Returns | Description |
|---|---|
| `Vec` `result` | Interpolated vector |

#### `v:unpack()`

Return every component, in order.

| Returns | Description |
|---|---|
| `number` `...` | The components |

```lua
shader:set_vec3("uColor", color:unpack())
```

### Mat

A matrix of `rows` x `cols`: **one flat Lua list** of `rows * cols` numbers in
row-major order (element `(i, j)` is `m[(i - 1) * m.cols + j]`), plus the
fields `rows` and `cols`.

`shader:set_mat4` expects column-major order: pass `m:transpose()`.

```lua
local A = pb.math.mat(2, 3, 1, 2, 3,
                            4, 5, 6)
print(A[4], A:get(2, 1))      -- 4.0  4.0
print(A * pb.math.vec(1, 1, 1)) -- Vec(6, 15)
```

| Field | Type | Description |
|---|---|---|
| `[integer]` | `number` | Element i of the flat list (row-major) |
| `rows` | `integer` | Number of rows |
| `cols` | `integer` | Number of columns |

| Operator | Operand | Result |
|---|---|---|
| `add` | `Mat\|number` | `Mat` |
| `sub` | `Mat\|number` | `Mat` |
| `mul` | `Vec` | `Vec` |
| `mul` | `Mat\|number` | `Mat` |
| `div` | `number` | `Mat` |
| `unm` |  | `Mat` |

#### `m:get(i, j)`

Element at row `i`, column `j` (1-based).

| Parameter | Type | Description |
|---|---|---|
| `i` | `integer` | Row |
| `j` | `integer` | Column |

| Returns | Description |
|---|---|
| `number` `value` | The element |

#### `m:set(i, j, value)`

Set the element at row `i`, column `j` (1-based). Returns the matrix itself.

| Parameter | Type | Description |
|---|---|---|
| `i` | `integer` | Row |
| `j` | `integer` | Column |
| `value` | `number` | New value |

| Returns | Description |
|---|---|
| `Mat` `m` | The same matrix |

#### `m:row(i)`

Row `i` as a new vector of `cols` components.

| Parameter | Type | Description |
|---|---|---|
| `i` | `integer` | Row |

| Returns | Description |
|---|---|
| `Vec` `row` | The row |

#### `m:col(j)`

Column `j` as a new vector of `rows` components.

| Parameter | Type | Description |
|---|---|---|
| `j` | `integer` | Column |

| Returns | Description |
|---|---|
| `Vec` `col` | The column |

#### `m:transpose()`

Same as `pb.math.transpose(m)`.

| Returns | Description |
|---|---|
| `Mat` `result` | `cols` x `rows` matrix |

#### `m:determinant()`

Same as `pb.math.determinant(m)`.

| Returns | Description |
|---|---|
| `number` `det` | The determinant |

#### `m:inverse()`

Same as `pb.math.inverse(m)`.

| Returns | Description |
|---|---|
| `Mat?` `result` | The inverse, or `nil` if the matrix is singular |
| `string?` `error` | `"matrix is singular"` |

#### `m:unpack()`

Return every element of the flat list, in row-major order.

| Returns | Description |
|---|---|
| `number` `...` | The elements |

### VecLike

A vector, a plain list of numbers or a table with `x`, `y` (and `z`, `w`).

`Vec|number[]|{x: number, y: number, z?: number, w?: number}`

### MathValue

A number, a vector or a matrix.

`number|Vec|Mat`

## pb.studio

Tools for building editors, studios, and exporters

#### `pb.studio.list_dir(path)`

List all files and folders in a **directory**.

Directory entries are returned with a trailing `"/"`.

| Parameter | Type | Description |
|---|---|---|
| `path` | `string` | Directory path to list |

| Returns | Description |
|---|---|
| `string[]?` `files` | List of file/folder names, or `nil` on failure |
| `string?` `err` | Error message if listing failed |

```lua
local files, err = pb.studio.list_dir(".")
if files then
    for _, name in ipairs(files) do print(name) end
end
```

#### `pb.studio.get_file_modified_time(path)`

Get the **last modified time** of a file (Unix timestamp).

Useful for **hot-reloading** assets when their file changes.

| Parameter | Type | Description |
|---|---|---|
| `path` | `string` | File path |

| Returns | Description |
|---|---|
| `integer?` `time` | Unix timestamp of last modification, or `nil` on failure |
| `string?` `err` | Error message if failed |

```lua
local mtime = pb.studio.get_file_modified_time("script.lua")
if mtime ~= last_mtime then reload() end
```

#### `pb.studio.copy_file(src, dest)`

**Copy** a file from source to destination.

Useful for exporting or packaging game assets.

| Parameter | Type | Description |
|---|---|---|
| `src` | `string` | Source file path |
| `dest` | `string` | Destination file path |

| Returns | Description |
|---|---|
| `boolean` `success` | `true` if copy succeeded |
| `string?` `err` | Error message if copy failed |

```lua
local ok, err = pb.studio.copy_file("assets/logo.png", "build/logo.png")
```

#### `pb.studio.make_dir(path)`

Create a directory and any missing parents (like `mkdir -p`).

| Parameter | Type | Description |
|---|---|---|
| `path` | `string` |  |

| Returns | Description |
|---|---|
| `true\|nil` `ok` |  |
| `string?` `error` |  |

#### `pb.studio.exists(path)`

`true/false` plus `"file"` or `"directory"`

| Parameter | Type | Description |
|---|---|---|
| `path` | `string` |  |

| Returns | Description |
|---|---|
| `boolean` `exists` |  |
| `"file"\|"directory"\|nil` `kind` |  |

#### `pb.studio.watch(paths)`

Watch files and/or directories (one level deep) for changes.

| Parameter | Type | Description |
|---|---|---|
| `paths` | `string\|string[]` |  |

| Returns | Description |
|---|---|
| `Watcher` |  |

```lua
local watcher = pb.studio.watch({ ".", "shaders" })
while running do
    for _, path in ipairs(watcher:poll()) do
        if path:match("%.lua$") then package.loaded.game = nil; game = require("game") end
    end
    ...
end
```

### Watcher

Tracks files for changes (hot reload). Made with `pb.studio.watch`.

#### `watcher:poll()`

Files added, changed or removed since the last poll (empty when nothing changed)

| Returns | Description |
|---|---|
| `string[]` |  |

#### `watcher:add(path)`

Watch one more file or directory

| Parameter | Type | Description |
|---|---|---|
| `path` | `string` |  |

## pb.ui

Immediate-mode GUI module (panels, buttons, sliders, checkboxes, text inputs, layouts)

#### `pb.ui.set_font(font?)`

Set the font used by **all** UI widgets (labels, buttons, sliders).

Must be called **before** `begin_frame()` (or at any time to switch fonts).
The UI keeps the font alive while it uses it; `font:destroy()` also removes
it from the UI, and `nil` clears it.

| Parameter | Type | Description |
|---|---|---|
| `font?` | `Font\|nil` | The loaded font to use, or `nil` |

```lua
local font = pb.text.load("font.ttf", 16)
pb.ui.set_font(font)
```

#### `pb.ui.begin_frame()`

Begin a new **UI frame**.

Call **once per frame** before any UI widgets. Reads the mouse state
from the active window automatically.

```lua
pb.renderer.begin_ui(W, H)
pb.ui.begin_frame()
-- ... draw UI widgets ...
pb.ui.end_frame()
pb.renderer.end_ui()
```

#### `pb.ui.end_frame()`

End the current **UI frame** and flush all pending draws.

Call **once per frame** after all UI widgets.

#### `pb.ui.label(text, x?, y?, r?, g?, b?, a?)`

Draw a **text label** at the given position.

Inside a layout, `x`/`y` can be omitted (the text is centered in the slot).

| Parameter | Type | Description |
|---|---|---|
| `text` | `string` | The text to display |
| `x?` | `number` | X position (omit inside a layout) |
| `y?` | `number` | Y position |
| `r?` | `number` | Red component (`0`–`1`, default `1`) |
| `g?` | `number` | Green component (`0`–`1`, default `1`) |
| `b?` | `number` | Blue component (`0`–`1`, default `1`) |
| `a?` | `number` | Alpha component (`0`–`1`, default `1`) |

Also: `fun(options: { text: string, x?: number, y?: number, color?: number[] })`

```lua
pb.ui.label("Score: 1200", 10, 10, 1.0, 1.0, 1.0, 1.0)
```

#### `pb.ui.panel(title?, x, y, w, h)`

Draw a **panel** (dark rectangle with optional title bar).

Returns the content area (below the title bar, inside the padding), ready
for `ui.begin_layout`.

| Parameter | Type | Description |
|---|---|---|
| `title?` | `string` | Title text for the header bar (`nil` for no title) |
| `x` | `number` | X position |
| `y` | `number` | Y position |
| `w` | `number` | Width |
| `h` | `number` | Height |

| Returns | Description |
|---|---|
| `number` `content_x` |  |
| `number` `content_y` |  |
| `number` `content_w` |  |
| `number` `content_h` |  |

Also: `fun(options: { title?: string, x: number, y: number, w: number, h: number }): number, number, number, number`

```lua
pb.ui.panel("Inventory", 10, 10, 300, 400)
```

#### `pb.ui.button(id, label, x?, y?, w?, h?, r?, g?, b?)`

Draw an interactive **button**. Returns `true` when clicked (on mouse release).

Each button needs a **unique** `id` string so the UI system can track
hover and active state across frames.

Also activated by Enter/Space while it has keyboard focus.

| Parameter | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier for this button |
| `label` | `string` | Text displayed on the button |
| `x?` | `number` | X position (omit inside a layout) |
| `y?` | `number` | Y position |
| `w?` | `number` | Width (default 120, or the layout's) |
| `h?` | `number` | Height (default: theme item_height) |
| `r?` | `number` | Background red component (`0`–`1`, default: theme `button`) |
| `g?` | `number` | Background green component |
| `b?` | `number` | Background blue component |

| Returns | Description |
|---|---|
| `boolean` `clicked` | `true` if the button was clicked this frame |

Also: `fun(options: { id: string, label?: string, x?: number, y?: number, w?: number, h?: number, color?: number[] }): boolean`

```lua
if pb.ui.button("btn_play", "Play", 100, 200, 120, 40) then
    start_game()
end
```

#### `pb.ui.slider(id, label, x?, y?, w?, h?, value, min, max)`

Draw an interactive **slider** for adjusting a numeric value.

Drag horizontally to change the value between `min` and `max`.
Each slider needs a **unique** `id` string.

Left/Right arrows move it while it has keyboard focus.

| Parameter | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier for this slider |
| `label` | `string` | Label text displayed on the slider |
| `x?` | `number\|nil` | X position (`nil` inside a layout) |
| `y?` | `number\|nil` | Y position |
| `w?` | `number\|nil` | Width |
| `h?` | `number\|nil` | Height |
| `value` | `number` | Current value |
| `min` | `number` | Minimum value |
| `max` | `number` | Maximum value |

| Returns | Description |
|---|---|
| `number` `value` | The (possibly updated) value |

Also: `fun(options: { id: string, label?: string, value: number, min?: number, max?: number, step?: number, x?: number, y?: number, w?: number, h?: number }): number`

```lua
volume = pb.ui.slider("vol", "Volume", 10, 100, 200, 20, volume, 0.0, 1.0)
```

#### `pb.ui.checkbox(id, label, checked, x?, y?, size?)`

Draw a **checkbox** with a label on its right. Click it (or focus it and
press Enter/Space) to toggle.

| Parameter | Type | Description |
|---|---|---|
| `id` | `string` |  |
| `label` | `string` |  |
| `checked` | `boolean` |  |
| `x?` | `number` |  |
| `y?` | `number` |  |
| `size?` | `number` | Box size (default 20) |

| Returns | Description |
|---|---|
| `boolean` `checked` | The new state |

Also: `fun(options: { id: string, label?: string, checked: boolean, x?: number, y?: number, w?: number, h?: number }): boolean`

```lua
sound_on = pb.ui.checkbox("sound", "Sound", sound_on, 20, 80)
sound_on = pb.ui.checkbox{ id = "sound", label = "Sound", checked = sound_on }  -- in a layout
```

#### `pb.ui.text_input(id, text, x?, y?, w?, h?)`

Single-line **text input** (UTF-8). Click it or Tab to it to type;
Backspace deletes, Ctrl+V pastes, Enter submits, Esc / clicking elsewhere
leaves it.

| Parameter | Type | Description |
|---|---|---|
| `id` | `string` |  |
| `text` | `string` | Current text |
| `x?` | `number` |  |
| `y?` | `number` |  |
| `w?` | `number` |  |
| `h?` | `number` |  |

| Returns | Description |
|---|---|
| `string` `text` | The (possibly edited) text |
| `boolean` `changed` | The text changed this frame |
| `boolean` `submitted` | Enter was pressed this frame |

Also: `fun(options: { id: string, text: string, placeholder?: string, max_length?: integer, x?: number, y?: number, w?: number, h?: number }): string, boolean, boolean`

```lua
local submitted
name, _, submitted = pb.ui.text_input{ id = "name", text = name, placeholder = "Your name" }
if submitted then save(name) end
```

#### `pb.ui.begin_layout(x?, y?, w?, options?)`

Start an automatic layout. Widgets without coordinates take its next slot.
Without x/y the layout fills the next slot of the enclosing layout (nesting).

| Parameter | Type | Description |
|---|---|---|
| `x?` | `number` |  |
| `y?` | `number` |  |
| `w?` | `number` |  |
| `options?` | `UiLayoutOptions` |  |

Also: `fun(options: UiLayoutOptions)`

```lua
local cx, cy, cw = pb.ui.panel("Settings", 20, 20, 260, 220)
pb.ui.begin_layout(cx, cy, cw)
volume = pb.ui.slider{ id = "vol", label = "Volume", value = volume }
muted = pb.ui.checkbox{ id = "mute", label = "Mute", checked = muted }
pb.ui.begin_layout(nil, nil, nil, { direction = "row", columns = 2 })
if pb.ui.button("ok", "OK") then apply() end
if pb.ui.button("cancel", "Cancel") then close() end
pb.ui.end_layout()
pb.ui.end_layout()
```

#### `pb.ui.end_layout()`

End the innermost layout.

| Returns | Description |
|---|---|
| `number` `used_width` |  |
| `number` `used_height` |  |

#### `pb.ui.layout_next(w?, h?)`

Reserve the next slot of the current layout (for custom drawing).

| Parameter | Type | Description |
|---|---|---|
| `w?` | `number` | Requested width (default: the layout's) |
| `h?` | `number` | Requested height (default: the layout's item height) |

| Returns | Description |
|---|---|
| `number` `x` |  |
| `number` `y` |  |
| `number` `w` |  |
| `number` `h` |  |

#### `pb.ui.spacer(size?)`

Empty space in the current layout.

| Parameter | Type | Description |
|---|---|---|
| `size?` | `number` | Default: theme spacing |

#### `pb.ui.get_focus()`

Id of the widget with keyboard focus, or `nil`.

| Returns | Description |
|---|---|
| `string?` |  |

#### `pb.ui.set_focus(id?)`

Give keyboard focus to a widget (`nil` clears). Tab / Shift+Tab also move it.

| Parameter | Type | Description |
|---|---|---|
| `id?` | `string\|nil` |  |

#### `pb.ui.wants_keyboard()`

`true` while a text input has focus: skip game shortcuts (WASD...) then.

| Returns | Description |
|---|---|
| `boolean` |  |

#### `pb.ui.set_theme(theme?)`

Change the UI look. Only the given keys change; `nil` restores the default.
Unknown keys raise an error.

| Parameter | Type | Description |
|---|---|---|
| `theme?` | `UiTheme\|nil` |  |

```lua
pb.ui.set_theme{ button = { 0.8, 0.3, 0.4 }, accent = { 1, 0.8, 0.2 }, corner_radius = 6 }
```

#### `pb.ui.get_theme()`

A copy of the current theme (every key filled in).

| Returns | Description |
|---|---|
| `UiTheme` |  |

### UiLayoutOptions

| Field | Type | Description |
|---|---|---|
| `x?` | `number` |  |
| `y?` | `number` |  |
| `w?` | `number` |  |
| `direction?` | `"column"\|"row"` | Default `"column"` |
| `spacing?` | `number` | Gap between items (default: theme spacing, or the parent's) |
| `item_height?` | `number` | Default item height (default: theme item_height, or the parent's) |
| `item_width?` | `number` | Fixed item width in a row |
| `columns?` | `integer` | Split a row's width evenly between this many items |

### UiTheme

| Field | Type | Description |
|---|---|---|
| `panel_bg?` | `number[]` | Colors are `{r, g, b, a?}` (0–1) |
| `panel_header?` | `number[]` |  |
| `panel_border?` | `number[]` |  |
| `title_text?` | `number[]` |  |
| `text?` | `number[]` |  |
| `text_muted?` | `number[]` | Placeholders |
| `button?` | `number[]` | Default button color |
| `button_text?` | `number[]` |  |
| `border?` | `number[]` |  |
| `slider_bg?` | `number[]` |  |
| `slider_fill?` | `number[]` |  |
| `slider_fill_active?` | `number[]` |  |
| `input_bg?` | `number[]` |  |
| `accent?` | `number[]` | Focus outline, check mark, caret |
| `header_height?` | `number` | Panel title bar height |
| `padding?` | `number` |  |
| `spacing?` | `number` |  |
| `item_height?` | `number` | Default widget height in layouts |
| `corner_radius?` | `number` | `0` = square corners |
