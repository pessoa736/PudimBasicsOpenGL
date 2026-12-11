# PudimBasicsGl - Pudim Basics OpenGL 

A minimal 2D graphics library for Lua using OpenGL. PudimBasicsGl focuses on the essentials: **window management**, **2D rendering**, **textures**, **input**, **audio**, **text**, **time**, **camera**, **shaders**, **math**, **file utilities**, and **immediate-mode UI**.

> [!WARNING]
> This project is **experimental**. APIs and features may change without notice — use with caution.

[Versão em Português (PT-BR)](README.pt-br.md)

## Contents

- [Features](#features)
- [Building](#building)
- [LSP Support](#lsp-support)
- [Installation via LuaRocks](#installation-via-luarocks)
- [Logging](#logging)
- [Usage](#usage)
  - [Main loop with pb.run](#main-loop-with-pbrun)
  - [Input Example](#input-example)
  - [Audio Example](#audio-example)
  - [Text Example](#text-example)
- [API Reference](#api-reference)
  - [pb](#pb)
  - [pb.window](#pbwindow)
  - [pb.renderer](#pbrenderer)
  - [pb.texture](#pbtexture)
  - [pb.input](#pbinput)
  - [pb.audio](#pbaudio)
  - [pb.text](#pbtext)
  - [pb.math](#pbmath)
  - [pb.studio](#pbstudio)
  - [pb.ui](#pbui)
  - [pb.shader](#pbshader)
  - [pb.time](#pbtime)
  - [pb.camera](#pbcamera)
  - [Color Format](#color-format)
  - [Shader Example](#shader-example)
- [Examples](#examples)
- [Dependencies](#dependencies)
- [Building](#building-1)
  - [Linux](#linux)
  - [macOS (experimental)](#macos-experimental)
  - [Windows (MSYS2/MinGW)](#windows-msys2mingw)
- [Tests](#tests)
- [Example Scripts](#example-scripts)
- [Command-line tool (pbgl)](#command-line-tool-pbgl)
- [Releasing](#releasing)
- [Credits](#credits)
- [License](#license)

## Features

- **Window**: Create and manage OpenGL windows with VSync, fullscreen, and resize support
- **Renderer**: Draw 2D primitives (pixels, lines, rectangles, rounded rectangles, circles, arcs, triangles, polygons, gradients) with automatic batch management, blend modes and render targets (draw into a texture)
- **Textures**: Load images (PNG, JPG, BMP, etc.) and draw them with rotation, tinting, chroma key, and sprite sheet support
- **Input**: Keyboard, mouse and gamepads: held keys, per-frame "just pressed/released", scroll, typed UTF-8 text, and simulated input for tests
- **Audio**: Load and play audio files (WAV, MP3, FLAC) with volume, pitch, pan, looping, seeking, streaming for long music and volume groups via [miniaudio](https://github.com/mackron/miniaudio)
- **Text**: Load TrueType fonts (.ttf) and render UTF-8 text (accented Latin characters included) with customizable size, color, and measurement via [stb_truetype](https://github.com/nothings/stb)
- **Time**: Delta time, FPS, and timing utilities
- **Camera**: 2D camera controls (position, zoom, rotation, look_at, screen/world conversion)
- **Shader**: Custom GLSL shaders — compile from strings or load from files, set uniforms (int, float, vec2-4, mat4)
- **Math**: Vector math (vec2/vec3/vec4), arithmetic, lerp, clamp, angle conversion, and constants (PI, TAU)
- **Studio**: File system utilities (list directory, create directories, file copy) and file watching for hot reload
- **UI**: Immediate-mode GUI (panels, labels, buttons, sliders, checkboxes, text inputs) with automatic layouts, keyboard focus and themes

## Building

The recommended way to install is via LuaRocks (see below). For local development:

```bash
make
```

This creates `PudimBasicsGl.so`, a Lua module that you can load with `require("PudimBasicsGl")`.

## LSP Support

`luals-addon/` is an addon for [lua-language-server](https://luals.github.io/) (VS Code's "Lua" extension, Neovim, Zed...). It gives autocomplete, type checking, and a **hover that shows what is inside each object**: the methods of a `Texture` or `Window`, the fields of `Color` or of the table `renderer.get_info()` returns, and the value of every constant (`pb.input.KEY_SPACE = 32`).

Enable it for every project that does `require("PudimBasicsGl")` (VS Code user `settings.json`):

```jsonc
{
    "Lua.workspace.userThirdParty": ["/path/to/PudimBasicsOpenGL/luals-addon"],
    "Lua.workspace.checkThirdParty": "Ask"
}
```

or for one project, in its `.luarc.json` (`pbgl new` writes this file):

```json
{ "workspace.library": ["/path/to/PudimBasicsOpenGL/luals-addon/PudimBasicsGl/library"] }
```

With LuaRocks, the folder is inside `luarocks show --rock-dir pudimbasicsgl`. See [luals-addon/README.md](luals-addon/README.md). The annotations (also in `library/PudimBasicsGl.lua`) are generated from `api/*.lua` and checked against the compiled module by the tests.

The types are named `PudimBasicsGl.Window`, `PudimBasicsGl.Texture`, `PudimBasicsGl.Sound`, `PudimBasicsGl.Font`, `PudimBasicsGl.Shader`, `PudimBasicsGl.Color`... (the short names `Window`, `Texture`... still work). Values returned by the API are typed already; annotate only your own fields:

```lua
---@class Player
---@field sprite PudimBasicsGl.Texture
---@field jump_sfx PudimBasicsGl.Sound
```

At run time, `print(obj)` shows an object's state: `Texture(64x64)`, `Window(800x600 "My game", current)`, `Sound(42.01s, playing, volume 0.5)`.

## Installation via LuaRocks

```bash
luarocks install pudimbasicsgl
```

Or build the current checkout with the development rockspec:

```bash
luarocks make rockspecs/pudimbasicsgl-scm-1.rockspec
```

The rockspec uses the `builtin` build type — LuaRocks compiles all `.c` sources directly into `.so` (Linux) or `.dll` (Windows), no makefile needed. The `make` command is only required for local development.

## Logging

The library never writes to stdout. Warnings and errors go to stderr; more detail is available on demand:

```lua
pb.set_log_level("info")   -- "none" | "error" | "warn" (default) | "info" | "debug"
print(pb.get_log_level())
```

Or set the `PB_LOG_LEVEL` environment variable, e.g. `PB_LOG_LEVEL=info lua game.lua` (shows the OpenGL version and loaded assets).

## Usage

```lua
local pb = require("PudimBasicsGl")

-- Create a window
local window = pb.window.create(800, 600, "My App")
pb.renderer.init()

-- Load a texture (optional)
local texture = pb.texture.load("sprite.png")

-- Main loop (you control it!)
while not pb.window.should_close(window) do
    pb.time.update()
    local dt = pb.time.delta()
    
    -- Your game logic here
    
    -- Get current window size (handles resize)
    local w, h = pb.window.get_size(window)
    
    -- Render
    pb.renderer.clear(0.1, 0.1, 0.15, 1.0)
    pb.renderer.begin(w, h)
    
    -- Draw primitives
    pb.renderer.rect_filled(100, 100, 50, 50, pb.renderer.colors.RED)
    pb.renderer.circle_filled(400, 300, 30, {r=0, g=1, b=0.5, a=1})
    
    -- Draw textures (auto-flushes primitives!)
    if texture then
        texture:draw(200, 200)  -- Simple draw
        texture:draw_rotated(400, 400, 64, 64, 45)  -- Rotated 45 degrees
    end
    
    pb.renderer.finish()
    
    pb.window.swap_buffers(window)
    pb.window.poll_events()
end

if texture then texture:destroy() end
pb.window.destroy(window)
```

### Main loop with pb.run

Writing the loop yourself (above) gives full control. For small games and prototypes, `pb.run` does the same with callbacks:

```lua
local pb = require("PudimBasicsGl")
local x = 100

pb.run {
    title = "My game", width = 800, height = 600,
    load = function(window) end,                -- once, after the window exists
    update = function(dt)                       -- every frame (or every `fixed_dt`)
        if pb.input.is_key_pressed(pb.input.KEY_RIGHT) then x = x + 200 * dt end
    end,
    draw = function(w, h)                       -- between renderer.begin and finish
        pb.renderer.rect_filled(x, h / 2, 32, 32, pb.renderer.colors.ORANGE)
    end,
    draw_ui = function(w, h) end,               -- screen space, after draw
}
```

It is a thin layer in Lua over the regular API: `pb.window`, `pb.renderer` and the rest work as usual in the callbacks. Unknown fields are an error (a typo like `updat` does not go unnoticed). All the options are in [docs/api.md](docs/api.md#pb).

### Input Example

```lua
-- Keyboard
if pb.input.is_key_pressed(pb.input.KEY_W) then
    player.y = player.y - speed * dt
end
if pb.input.is_key_pressed(pb.input.KEY_ESCAPE) then
    break
end

-- Mouse
local mx, my = pb.input.get_mouse_position()
if pb.input.is_mouse_button_pressed(pb.input.MOUSE_LEFT) then
    -- handle click
end
```

### Audio Example

```lua
local music = pb.audio.load("music.mp3")
music:set_looping(true)
music:set_volume(0.8)
music:play()

-- Later...
music:pause()
music:resume()
music:stop()
music:destroy()

pb.audio.set_master_volume(0.5)
pb.audio.shutdown()
```

### Text Example

```lua
-- Load a TrueType font at 32px
local font = pb.text.load("my_font.ttf", 32)

-- Draw text (auto-flushing handles switching from primitives)
font:draw("Hello, World!", 100, 100, 1, 1, 1) -- white text
font:draw("Colored!", 100, 150, {r=1, g=0.5, b=0, a=1}) -- orange text

-- Measure text dimensions
local w, h = font:measure("Hello, World!")

-- Change font size dynamically
font:set_size(48)

-- Cleanup
font:destroy()
```

## API Reference

The tables below are generated from `api/*.lua`; the full reference, with the parameters, return values and examples of every function, is in [docs/api.md](docs/api.md).

### pb

<!-- api:pb -->
| Function | Description |
|---|---|
| `set_log_level(level)` | Set how much is logged (to stderr) |
| `get_log_level()` | Current log level |
| `run(config)` | Optional main loop: opens the window and calls `load`, `update`, `draw` |
<!-- /api:pb -->

### pb.window

<!-- api:window -->
| Function | Description |
|---|---|
| `create(width, height, title)` | Create a window (becomes the current one), returns window handle |
| `destroy(window)` | Destroy window and free resources (a new window can be created afterwards) |
| `should_close(window)` | Check if window should close |
| `close(window)` | Signal window to close |
| `swap_buffers(window)` | Present the rendered frame |
| `poll_events()` | Process window events and start a new input frame (call once per frame) |
| `make_current(window)` | Target this window for drawing, input and UI (multi-window) |
| `is_current(window)` | Check if this window is the current target |
| `get_framebuffer_size(window)` | Get drawable size in pixels (larger than `get_size` on HiDPI) |
| `get_size(window)` | Get window dimensions |
| `set_size(window, width, height)` | Set window dimensions |
| `set_title(window, title)` | Change window title |
| `get_handle(window)` | Get native GLFW handle |
| `set_vsync(window, enabled)` | Enable/disable VSync |
| `get_vsync(window)` | Check if VSync is enabled |
| `set_fullscreen(window, fullscreen)` | Set fullscreen mode |
| `is_fullscreen(window)` | Check if fullscreen |
| `toggle_fullscreen(window)` | Toggle fullscreen mode |
| `get_position(window)` | Get window position |
| `set_position(window, x, y)` | Set window position |
| `focus(window)` | Focus the window |
| `is_focused(window)` | Check if window has focus |
| `set_resizable(window, resizable)` | Enable/disable resize |
| `on_resize(window, fn?)` | Call `fn(width, height)` (framebuffer pixels) after a resize; `nil` removes it |
| `on_focus(window, fn?)` | Call `fn(focused)` when the window gains/loses focus |
<!-- /api:window -->

**Multiple windows:** several windows can be open at once. Drawing, `pb.input` and `pb.ui` always target the *current* window (the last one created, or the one passed to `make_current`). Windows share textures, fonts and shaders. When every window is destroyed, textures and shaders become invalid (`is_valid()` returns `false`, drawing them is a no-op); fonts are rebuilt automatically in the next window.

### pb.renderer

<!-- api:renderer -->
| Function | Description |
|---|---|
| `init()` | Create the renderer's GPU objects; returns `true` or `nil, err` (optional, done lazily) |
| `clear(r, g, b, a?)` | Clear screen with color |
| `begin(width, height)` | Begin 2D rendering batch |
| `finish()` | End rendering batch |
| `flush()` | Flush without ending batch |
| `pixel(x, y, r, g?, b?, a?)` | Draw a point |
| `line(x1, y1, x2, y2, r, g?, b?, a?)` | Draw a line |
| `rect(x, y, width, height, r, g?, b?, a?)` | Draw rectangle outline |
| `rect_filled(x, y, width, height, r, g?, b?, a?)` | Draw filled rectangle |
| `circle(cx, cy, radius, r, g?, b?, a?)` | Draw circle outline |
| `circle_filled(cx, cy, radius, r, g?, b?, a?)` | Draw filled circle |
| `triangle(x1, y1, x2, y2, x3, y3, r, g?, b?, a?)` | Draw triangle outline |
| `triangle_filled(x1, y1, x2, y2, x3, y3, r, g?, b?, a?)` | Draw filled triangle |
| `set_point_size(size)` | Set the point size of `pixel` |
| `get_point_size()` | Current point size |
| `set_line_width(width)` | Set the width of lines and outlines (any width, drawn as triangles) |
| `get_line_width()` | Current line width |
| `polyline(points, r, g?, b?, a?)` | Open line through `{x1, y1, x2, y2, ...}` (or `{{x, y}, ...}`) |
| `polygon(points, r, g?, b?, a?)` | Polygon outline |
| `polygon_filled(points, r, g?, b?, a?)` | Filled polygon (concave shapes work) |
| `arc(cx, cy, radius, start_deg, end_deg, r, g?, b?, a?)` | Arc (0° = right, clockwise) |
| `arc_filled(cx, cy, radius, start_deg, end_deg, r, g?, b?, a?)` | Pie slice (0° = right, clockwise) |
| `rect_rounded(x, y, w, h, radius, r, g?, b?, a?)` | Rounded rectangle outline |
| `rect_rounded_filled(x, y, w, h, radius, r, g?, b?, a?)` | Filled rounded rectangle |
| `set_blend_mode(mode)` | `"alpha"` (default), `"add"`, `"multiply"`, `"premultiplied"` or `"none"` |
| `get_blend_mode()` | Current blend mode |
| `set_target(texture?)` | Draw into a render target texture, `nil` = back to the window |
| `get_target()` | Texture being drawn into, or `nil` for the window |
| `color(r, g?, b?, a?)` | Create a color table (0.0-1.0 floats or hex) |
| `color255(r, g, b, a?)` | Create a color table from 0-255 integers |
| `color_unpack(color)` | Unpack Color table → r, g, b, a (0.0-1.0) |
| `set_clear_color(r, g, b, a?)` | Set OpenGL clear color state |
| `enable_depth_test(enable)` | Enable/disable OpenGL depth testing |
| `enable_blend(enable)` | Shortcut for `set_blend_mode("alpha")` / `set_blend_mode("none")` |
| `set_viewport(x, y, width, height)` | Set the OpenGL viewport |
| `get_info()` | Get OpenGL info table (`version`, `renderer`, `vendor`, `glsl_version`) |
| `begin_ui(width, height)` | Begin screen-space rendering that ignores the camera |
| `end_ui()` | End UI mode rendering |
| `rect_gradient(x, y, width, height, top_r, top_g?, top_b?, top_a?, bot_r?, bot_g?, bot_b?, bot_a?)` | Draw a vertical color gradient rectangle |
| `read_pixel(x, y, screen_height)` | Read a pixel from the framebuffer (returns r, g, b, a) |
<!-- /api:renderer -->

**Predefined colors:** `pb.renderer.colors.WHITE`, `BLACK`, `RED`, `GREEN`, `BLUE`, `YELLOW`, `CYAN`, `MAGENTA`, `ORANGE`, `PURPLE`, `GRAY`, `DARK_GRAY`, `LIGHT_GRAY`.

Coordinates and sizes accept fractional values (sub-pixel precision), so movement with a camera or `dt` stays smooth.

### pb.texture

<!-- api:texture -->
| Function | Description |
|---|---|
| `load(filepath)` | Load texture from file (PNG, JPG, BMP, TGA) |
| `load_with_colorkey(filepath, r, g, b)` | Load texture and make a specific color transparent |
| `create(width, height, data?)` | Create texture with optional RGBA data |
| `flush()` | Flush pending texture draws |
| `create_target(width, height)` | Create an empty texture to draw into (`renderer.set_target`) |
<!-- /api:texture -->

#### Texture Methods

<!-- api:Texture -->
| Method | Description |
|---|---|
| `texture:draw(x, y, width?, height?)` | Draw at position |
| `texture:draw_tinted(x, y, width, height, r, g, b, a?)` | Draw with color tint |
| `texture:draw_rotated(x, y, width, height, angle)` | Draw rotated (degrees) |
| `texture:draw_ex(x, y, width, height, angle, origin_x?, origin_y?, r?, g?, b?, a?)` | Full control draw |
| `texture:draw_region(x, y, width, height, src_x, src_y, src_width, src_height)` | Draw sprite sheet region |
| `texture:draw_region_ex(x, y, width, height, src_x, src_y, src_width, src_height, angle?, origin_x?, origin_y?, r?, g?, b?, a?)` | Region with rotation/tint |
| `texture:draw_quad(points, uvs?, r?, g?, b?, a?)` | Draw any 4 corners with any UVs |
| `texture:get_size()` | Get width, height |
| `texture:get_width()` | Get width |
| `texture:get_height()` | Get height |
| `texture:set_filter(filter)` | Pixel-art or smooth scaling |
| `texture:set_wrap(wrap)` | What UVs outside 0..1 show |
| `texture:is_valid()` | `false` after `destroy()` or once all windows are gone |
| `texture:is_target()` | `true` for render targets |
| `texture:destroy()` | Free texture resources |
<!-- /api:Texture -->

Render target example:

```lua
local canvas = pb.texture.create_target(320, 180)
canvas:set_filter("nearest")
-- every frame
pb.renderer.begin(w, h)
pb.renderer.set_target(canvas)
pb.renderer.clear(0, 0, 0, 0)
draw_world()                     -- drawn at 320x180
pb.renderer.set_target(nil)
canvas:draw(0, 0, w, h)          -- scaled to the window
pb.renderer.finish()
```

### pb.input

<!-- api:input -->
| Function | Description |
|---|---|
| `is_key_pressed(key)` | Check if a key is currently held down |
| `is_key_released(key)` | Check if a key is not held down |
| `is_mouse_button_pressed(button)` | Check if a mouse button is held down |
| `get_mouse_position()` | Get cursor position (x, y) |
| `set_mouse_position(x, y)` | Set cursor position |
| `set_cursor_visible(visible)` | Show/hide the cursor |
| `set_cursor_locked(locked)` | Lock/unlock cursor (FPS-style) |
| `is_key_just_pressed(key)` | `true` only in the frame the key went down |
| `is_key_just_released(key)` | `true` only in the frame the key went up |
| `is_key_repeated(key)` | Went down or was auto-repeated by the OS this frame |
| `is_mouse_button_just_pressed(button)` | `true` only in the frame the button went down |
| `is_mouse_button_just_released(button)` | `true` only in the frame the button went up |
| `get_scroll()` | Wheel/touchpad movement this frame (dx, dy) |
| `get_text()` | UTF-8 text typed this frame |
| `inject_key(key, down)` | Simulate a key event (tests, replays, on-screen controls) |
| `inject_mouse_button(button, down)` | Simulate a mouse button event |
| `inject_mouse_position(x, y)` | Simulate the mouse moving to (x, y) |
| `inject_scroll(dx, dy?)` | Simulate wheel movement |
| `inject_text(text)` | Simulate typed text (UTF-8) |
| `get_gamepads()` | Ids of connected gamepads (starting at 1) |
| `is_gamepad_connected(id?)` | Check if a gamepad is connected |
| `get_gamepad_name(id?)` | Gamepad name, or `nil` |
| `get_gamepad_axis(id, axis)` | Stick/trigger value (-1..1) |
| `is_gamepad_button_pressed(id, button)` | Gamepad buttons |
| `is_gamepad_button_just_pressed(id, button)` | `true` only in the frame the button went down. |
| `is_gamepad_button_just_released(id, button)` | `true` only in the frame the button went up. |
<!-- /api:input -->

A frame is the time between two `pb.window.poll_events()` calls, so call it once per frame.

#### Key Constants

`KEY_A` to `KEY_Z`, `KEY_0` to `KEY_9`, `KEY_F1` to `KEY_F12`, `KEY_SPACE`, `KEY_ESCAPE`, `KEY_ENTER`, `KEY_KP_ENTER`, `KEY_TAB`, `KEY_BACKSPACE`, `KEY_DELETE`, `KEY_INSERT`, `KEY_HOME`, `KEY_END`, `KEY_PAGE_UP`, `KEY_PAGE_DOWN`, `KEY_UP`, `KEY_DOWN`, `KEY_LEFT`, `KEY_RIGHT`, `KEY_LEFT_SHIFT`, `KEY_RIGHT_SHIFT`, `KEY_LEFT_CTRL`, `KEY_RIGHT_CTRL`, `KEY_LEFT_ALT`, `KEY_RIGHT_ALT`, `KEY_LEFT_SUPER`, `KEY_RIGHT_SUPER`

#### Mouse and Gamepad Constants

`MOUSE_LEFT`, `MOUSE_RIGHT`, `MOUSE_MIDDLE`, `MOUSE_4`, `MOUSE_5`

`GAMEPAD_A`, `GAMEPAD_B`, `GAMEPAD_X`, `GAMEPAD_Y` (aliases `GAMEPAD_CROSS`, `GAMEPAD_CIRCLE`, `GAMEPAD_SQUARE`, `GAMEPAD_TRIANGLE`), `GAMEPAD_LEFT_BUMPER`, `GAMEPAD_RIGHT_BUMPER`, `GAMEPAD_BACK`, `GAMEPAD_START`, `GAMEPAD_GUIDE`, `GAMEPAD_LEFT_THUMB`, `GAMEPAD_RIGHT_THUMB`, `GAMEPAD_DPAD_UP/RIGHT/DOWN/LEFT`, `GAMEPAD_AXIS_LEFT_X/LEFT_Y/RIGHT_X/RIGHT_Y/LEFT_TRIGGER/RIGHT_TRIGGER`

### pb.audio

<!-- api:audio -->
| Function | Description |
|---|---|
| `load(filepath, options?)` | Load audio file (WAV, MP3, FLAC), returns Sound. `options = { stream = true, group = g }` |
| `new_group()` | Create a volume group (e.g. music / sfx) with `set_volume`, `get_volume`, `pause`, `resume`, `is_paused`, `destroy` |
| `set_master_volume(volume)` | Set master volume (0.0–2.0) |
| `get_master_volume()` | Get current master volume |
| `shutdown()` | Shutdown audio engine |
<!-- /api:audio -->

#### Sound Methods

<!-- api:Sound -->
| Method | Description |
|---|---|
| `sound:play()` | Play from the beginning |
| `sound:stop()` | Stop and rewind |
| `sound:pause()` | Pause at current position |
| `sound:resume()` | Resume from paused position |
| `sound:is_playing()` | Check if playing |
| `sound:set_looping(loop)` | Enable/disable looping |
| `sound:is_looping()` | Check if looping |
| `sound:set_volume(volume)` | Set volume (0.0 = silent, 1.0 = normal) |
| `sound:get_volume()` | Get current volume |
| `sound:set_pitch(pitch)` | Set pitch (1.0 = normal, 0.5 = slow, 2.0 = fast) |
| `sound:get_pitch()` | Get current pitch |
| `sound:set_pan(pan)` | Stereo position (-1 left, 0 center, 1 right) |
| `sound:get_pan()` | Current stereo position |
| `sound:get_duration()` | Length in seconds |
| `sound:get_position()` | Playback position in seconds |
| `sound:seek(seconds)` | Jump to a position |
| `sound:is_streamed()` | Loaded with `stream = true` |
| `sound:destroy()` | Free sound resources |
<!-- /api:Sound -->

### pb.text

<!-- api:text -->
| Function | Description |
|---|---|
| `load(filepath, size?)` | Load a TrueType font (.ttf) at pixel size (default 24), returns Font |
| `flush()` | Flush pending text draws |
<!-- /api:text -->

#### Font Methods

<!-- api:Font -->
| Method | Description |
|---|---|
| `font:draw(text, x, y, r, g?, b?, a?)` | Draw UTF-8 text at position with color (Latin with accents, `€`, dashes and quotes; other characters show as `?`) |
| `font:measure(text)` | Get text width and height without drawing |
| `font:set_size(size)` | Change font size (re-rasterizes atlas) |
| `font:get_size()` | Get current font size in pixels |
| `font:get_line_height()` | Get line height in pixels |
| `font:destroy()` | Free font resources |
<!-- /api:Font -->

### pb.math

<!-- api:math -->
| Function | Description |
|---|---|
| `lerp(a, b, t)` | Linear interpolation (numbers, vectors, matrices) |
| `clamp(value, min, max)` | Clamp value between min and max |
| `radians(degrees)` | Convert degrees to radians |
| `degrees(radians)` | Convert radians to degrees |
| `vec(...)` | Create a vector of N components |
| `mat(rows, cols, ...)` | Create a rows x cols matrix (flat list) |
| `identity(n)` | Identity matrix n x n |
| `add(a, b)` | a + b (numbers, vectors, matrices) |
| `sub(a, b)` | a - b (numbers, vectors, matrices) |
| `mul(a, b)` | a * b (matrix product, matrix x vector, scale) |
| `div(a, b)` | a / b (element by element) |
| `dot(a, b)` | Dot product of vectors |
| `cross(a, b)` | Cross product (3D, or 2D as a number) |
| `length(v)` | Vector length |
| `normalize(v)` | Normalize vector |
| `distance(a, b)` | Distance between two points |
| `transpose(m)` | Transposed matrix |
| `determinant(m)` | Determinant of a square matrix |
| `inverse(m)` | Inverse of a square matrix |
| `vec2(x?, y?)` | Create a 2D vector (deprecated) |
| `vec3(x?, y?, z?)` | Create a 3D vector (deprecated) |
| `vec4(x?, y?, z?, w?)` | Create a 4D vector (deprecated) |
| `vec_add(v1, v2)` | Add vectors (deprecated) |
| `vec_sub(v1, v2)` | Subtract vectors (deprecated) |
| `vec_scale(v, scalar)` | Scale a vector (deprecated) |
| `vec_length(v)` | Vector length (deprecated) |
| `vec_normalize(v)` | Normalize a vector (deprecated) |
| `vec_dot(v1, v2)` | Dot product (deprecated) |
<!-- /api:math -->

**Constants:** `pb.math.PI`, `pb.math.TAU`, `pb.math.HALF_PI`

### pb.studio

<!-- api:studio -->
| Function | Description |
|---|---|
| `list_dir(path)` | Returns a table of file names in the directory |
| `get_file_modified_time(path)` | Get file modification timestamp (useful for hot-reload) |
| `copy_file(src, dest)` | Copy a file from src to dst |
| `make_dir(path)` | Create a directory and its parents |
| `exists(path)` | `true/false` plus `"file"` or `"directory"` |
| `watch(paths)` | File watcher: `watcher:poll()` returns the files changed since the last poll |
<!-- /api:studio -->

### pb.ui

Immediate-mode GUI widgets. First call `set_font` before the first frame.

<!-- api:ui -->
| Function | Description |
|---|---|
| `set_font(font?)` | Set the font used by UI widgets (`nil` clears) |
| `begin_frame()` | Begin a new UI frame (reads mouse state automatically) |
| `end_frame()` | End current UI frame and draw everything |
| `label(text, x?, y?, r?, g?, b?, a?)` | Draw a text label |
| `panel(title?, x, y, w, h)` | Draw a background panel with title |
| `button(id, label, x?, y?, w?, h?, r?, g?, b?)` | Draw an interactive button (returns true if clicked) |
| `slider(id, label, x?, y?, w?, h?, value, min, max)` | Draw an interactive slider (returns updated value) |
| `checkbox(id, label, checked, x?, y?, size?)` | Checkbox (returns the new state) |
| `text_input(id, text, x?, y?, w?, h?)` | Text field (returns text, changed, submitted) |
| `begin_layout(x?, y?, w?, options?)` | Automatic column/row layout; widgets without coordinates take the next slot |
| `end_layout()` | End the innermost layout (returns the size used) |
| `layout_next(w?, h?)` | Reserve the next slot (for custom drawing) |
| `spacer(size?)` | Empty space in the layout |
| `get_focus()` | Id of the widget with keyboard focus (Tab, Shift+Tab, Enter/Space, arrows, Esc) |
| `set_focus(id?)` | Give keyboard focus to a widget (`nil` clears) |
| `wants_keyboard()` | `true` while a text input has focus (skip game shortcuts) |
| `set_theme(theme?)` | Change colors, spacing and `corner_radius` |
| `get_theme()` | Copy of the current theme |
<!-- /api:ui -->

Every widget also accepts an options table, e.g. `pb.ui.button{ id = "ok", label = "OK" }`. `panel` returns its content area:

```lua
local x, y, w = pb.ui.panel("Settings", 20, 20, 260, 200)
pb.ui.begin_layout(x, y, w)
volume = pb.ui.slider{ id = "vol", label = "Volume", value = volume }
muted = pb.ui.checkbox{ id = "mute", label = "Mute", checked = muted }
name = pb.ui.text_input{ id = "name", text = name, placeholder = "Player name" }
pb.ui.end_layout()
```

### pb.shader

<!-- api:shader -->
| Function | Description |
|---|---|
| `create(vertex_src, fragment_src)` | Compile a shader from GLSL source strings, returns Shader |
| `load(vertex_path, fragment_path)` | Load and compile shader from files, returns Shader (supports `shader:reload()` and `shader:reload_if_changed()`) |
| `unuse()` | Return to the built-in shaders |
<!-- /api:shader -->

#### Shader Methods

<!-- api:Shader -->
| Method | Description |
|---|---|
| `shader:use()` | Draw primitives and textures with this shader until `unuse()` |
| `shader:unuse()` | Return to the built-in shaders |
| `shader:set_int(name, value)` | Set an integer uniform |
| `shader:set_float(name, value)` | Set a float uniform |
| `shader:set_vec2(name, x, y)` | Set a vec2 uniform |
| `shader:set_vec3(name, x, y, z)` | Set a vec3 uniform |
| `shader:set_vec4(name, x, y, z, w)` | Set a vec4 uniform |
| `shader:set_mat4(name, matrix)` | Set a mat4 uniform (16 floats, column-major) |
| `shader:get_id()` | Get the OpenGL program ID |
| `shader:is_valid()` | Check if the shader compiled successfully |
| `shader:reload()` | Rebuild a shader made with `shader.load` from its files. |
| `shader:reload_if_changed()` | `true` if its files changed and it was rebuilt, `false` if unchanged, `nil, err` if the edit does not compile (reported once per change) |
| `shader:destroy()` | Free shader GPU resources |
<!-- /api:Shader -->

### pb.time

<!-- api:time -->
| Function | Description |
|---|---|
| `get()` | Get total time since init |
| `delta()` | Get time since last frame |
| `update()` | Update time system (call once per frame) |
| `fps()` | Get current FPS |
| `sleep(seconds)` | Pause the program (real sleep, no busy-wait) |
<!-- /api:time -->

### pb.camera

<!-- api:camera -->
| Function | Description |
|---|---|
| `set_position(x, y)` | Set camera world offset (0,0 = no offset) |
| `get_position()` | Get camera position → x, y |
| `move(dx, dy)` | Move camera by delta |
| `set_zoom(zoom)` | Set zoom level (1.0 = normal, >1 = zoom in) |
| `get_zoom()` | Get current zoom level |
| `set_rotation(angle)` | Set rotation in degrees |
| `get_rotation()` | Get rotation in degrees |
| `look_at(x, y, screen_width, screen_height)` | Center camera on world point |
| `reset()` | Reset to defaults (pos=0,0  zoom=1  rot=0) |
| `screen_to_world(sx, sy)` | Convert screen → world coordinates |
| `world_to_screen(wx, wy)` | Convert world → screen coordinates |
<!-- /api:camera -->

### Color Format

Colors can be passed as:
- Table: `{r=1.0, g=0.5, b=0.0, a=1.0}`
- Individual values: `r, g, b, a` (alpha optional, defaults to 1.0)

The drawing functions read the named fields only: a list such as `{1, 0, 0}` is not a color there (it draws black). `pb.ui` options, `ui.set_theme` and `pb.run`'s `clear_color` accept both forms.

### Shader Example

```lua
-- While active, a custom shader replaces the built-in shader for
-- primitives and textures (text keeps the built-in one).
local vs = [[
#version 330 core
layout(location = 0) in vec2 aPos;    // pixel position
layout(location = 1) in vec4 aColor;  // vertex color
uniform mat4 projection;              // filled in by the renderer (camera/UI aware)
out vec4 vColor;
void main() { vColor = aColor; gl_Position = projection * vec4(aPos, 0.0, 1.0); }
]]
local fs = [[
#version 330 core
in vec4 vColor;
out vec4 FragColor;
uniform float uTime;
void main() { FragColor = vColor * vec4(sin(uTime)*0.5+0.5, 0.3, 0.8, 1.0); }
]]

local shader = assert(pb.shader.create(vs, fs))
shader:use()                                -- flushes what was drawn before
shader:set_float("uTime", pb.time.get())
pb.renderer.rect_filled(0, 0, 200, 200, 1, 1, 1, 1)   -- drawn with the shader
shader:unuse()                              -- back to the built-in shader
shader:destroy()
```

Vertex layout a custom shader receives:

| Drawing | Attributes | Uniforms filled in (if declared) |
|---------|------------|----------------------------------|
| Primitives | `0: vec2 aPos`, `1: vec4 aColor` | `mat4 projection`, `float pointSize` |
| Textures | `0: vec2 aPos`, `1: vec2 aTexCoord`, `2: vec4 aColor` | `mat4 projection`, `sampler2D textureSampler` |

## Examples

We provide several example scripts in the `examples/` directory. A new OOP-style demo demonstrates the object-style API (method calls via `:`) — it shows `window:should_close()`, `texture:draw()`, `pb.time:update()` and a simple render loop.

Run the demo after building/installing the module locally:

```bash
# Build/install locally (optional)
luarocks make --local rockspecs/pudimbasicsgl-scm-1.rockspec

# Run example (ensures local .so is in package.cpath)
lua -e "package.cpath='./?.so;'..package.cpath" examples/oop_demo.lua
```

`tests/test_oop.lua` is a minimal non-visual smoke test of the object-style API.

## Dependencies

- GLFW3
- OpenGL 3.3+
- Lua 5.4 or 5.5

## Building

### Linux

```bash
make
```

The makefile auto-detects your Lua version. To build for a specific version:

```bash
make LUA_VERSION=5.4   # Force Lua 5.4
make LUA_VERSION=5.5   # Force Lua 5.5
```

### macOS (experimental)

```bash
brew install glfw lua pkgconf
make
```

macOS support is built and tested in CI without a display; please report problems.

### Windows (MSYS2/MinGW)

1. Install MSYS2 and open the UCRT64 terminal
2. Install dependencies:
```bash
pacman -S make mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-glfw mingw-w64-ucrt-x86_64-lua
```
3. Build:
```bash
make
```

This creates `PudimBasicsGl.dll`. Use with:
```lua
-- Windows
package.cpath = ".\\?.dll;" .. package.cpath
local pb = require("PudimBasicsGl")
```

## Tests

```bash
make test            # build + run tests/test_*.lua (needs a display)
./run_tests.sh       # same, starts Xvfb automatically on headless Linux
./run_tests.sh render              # only test files whose name contains "render"
PB_TEST_NO_WINDOW=1 make test      # only the tests that need no OpenGL window
make test LUA=lua5.4               # pick the interpreter
```

Each `tests/test_*.lua` file is a standalone script using `tests/helper.lua`; rendering tests draw and check the result with `renderer.read_pixel`. CI runs the full suite on Linux (Lua 5.4 and 5.5, under Xvfb), builds the LuaRocks dev rockspec, and runs the headless tests on Windows (MSYS2) and macOS.

For a LuaRocks build of the current checkout use `luarocks make rockspecs/pudimbasicsgl-scm-1.rockspec`.

### Changing the API

The API is described once, in `api/*.lua`. `lua scripts/gen_api.lua` (or `make docs`) generates from it the LuaLS annotations (`library/` and `luals-addon/`), [docs/api.md](docs/api.md) and the API tables of both READMEs. `tests/test_api.lua` fails when a C function, method or constant is not described there (or the other way around), when a constant has a different value, when a generated file is out of date, or when a README, the agent guide or an example uses a `pb.*` function that does not exist. See [api/README.md](api/README.md).

## Example Scripts

- `examples/main.lua` - Basic rendering demo
- `examples/minimal.lua` - Minimal example
- `examples/run_demo.lua` - The optional `pb.run` main loop (callbacks, fixed time step)
- `examples/texture_demo.lua` - Texture loading and drawing
- `examples/window_demo.lua` - VSync and window features
- `examples/input_demo.lua` - Keyboard and mouse input demo
- `examples/audio_demo.lua` - Audio loading and playback demo
- `examples/oop_demo.lua` - Object-oriented style API demo
- `examples/text_demo.lua` - Text rendering and font loading demo
- `examples/camera_demo.lua` - 2D camera pan, zoom, rotation and coordinate conversion demo
- `examples/shader_demo.lua` - Custom GLSL shader with animated color wave effect
- `examples/ui_demo.lua` - UI layout, text input, checkbox, focus and themes, plus a render target, blend modes and polygons
- `examples/api_reference.lua` - Complete API reference example
## Command-line tool (pbgl)

A small CLI named `pbgl` is installed with the rock (Linux, macOS and Windows):

- `pbgl new <name>`: create a project. `main.lua` opens the window and runs the loop; `game.lua` holds your game and is **reloaded when you save it**, with errors shown without closing the window. Also creates `assets/` and a `.luarc.json` for autocompletion.
- `pbgl run [dir|file.lua]`: run a project (its `main.lua`) from its own directory.
- `pbgl show-examples`: copy the bundled example scripts to `./demos/`.
- `pbgl version`: print `PudimBasicsGl.VERSION`.

```bash
pbgl new mygame
pbgl run mygame
```

Make sure `~/.luarocks/bin` is in your PATH so you can call `pbgl` directly:

```bash
export PATH="$HOME/.luarocks/bin:$PATH"
```
## Releasing

See [CHANGELOG.md](CHANGELOG.md). Versions are `MAJOR.MINOR.PATCH-REVISION` (SemVer + LuaRocks revision).

1. Rename `## [Unreleased]` in `CHANGELOG.md` to `## [X.Y.Z] - date`.
2. `lua scripts/new_release.lua X.Y.Z-1` creates `rockspecs/pudimbasicsgl-X.Y.Z-1.rockspec` from the dev rockspec.
3. Commit, then `git tag vX.Y.Z-1 && git push origin master vX.Y.Z-1`.

The `Release` workflow tests the tag, creates the GitHub release with the `.src.rock` attached and uploads to LuaRocks when the `LUAROCKS_API_KEY` secret is set.

## Credits

- Sample audio file (`examples/example.mp3`) from [file-examples.com](https://file-examples.com/index.php/sample-audio-files/sample-mp3-download/) — used for testing/demo purposes only.
- [miniaudio](https://github.com/mackron/miniaudio) — single-header audio library by David Reid (public domain / MIT-0).
- [stb_image](https://github.com/nothings/stb) — single-header image loader by Sean Barrett (public domain / MIT).
- [stb_truetype](https://github.com/nothings/stb) — single-header TrueType font rasterizer by Sean Barrett (public domain / MIT).
- [GLAD](https://glad.dav1d.de/) — OpenGL loader generator.

## License

MIT
