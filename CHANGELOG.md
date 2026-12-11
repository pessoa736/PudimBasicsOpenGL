# Changelog

All notable changes to PudimBasicsGl are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
versions follow [Semantic Versioning](https://semver.org/) plus a LuaRocks
revision: `MAJOR.MINOR.PATCH-REVISION` (the revision only changes when the
rockspec alone changes). To release, rename `[Unreleased]` to the new version
and run `lua scripts/new_release.lua X.Y.Z-1` (see the script for the steps).

## [1.4.0] - 2026-12-11

### Added

- **`pb.math` vectors and matrices of any size.** One constructor,
  `pb.math.vec(...)`, makes vectors of N components (a Lua list with a
  metatable; `v.x`/`v.y`/`v.z`/`v.w` read and write components 1-4), and
  `pb.math.mat(rows, cols, ...)` makes matrices of rows x cols stored as **one
  flat list** in row-major order, with `rows` and `cols` fields. The `+ - * /`
  operators and `pb.math.add/sub/mul/div` work between matrices, vectors and
  numbers (matrix product, matrix x vector, vector x matrix, scaling, element
  by element). New: `identity`, `dot`, `cross` (3D, or 2D as a number),
  `length`, `normalize`, `distance`, `transpose`, `determinant`, `inverse`, and
  `lerp` on vectors and matrices; methods on the objects (`v:length()`,
  `m:get(i, j)`, `m:inverse()`...) and `tostring` (`Vec(1, 2)`, `Mat2x2(1, 2; 3, 4)`).
  `shader:set_mat4` expects column-major order: pass `m:transpose()`.
- The API generator writes `---@operator` annotations for classes
  (`operators` in `api/*.lua`), so LuaLS types `v + w`, `A * v`, etc.

### Deprecated

- `pb.math.vec2`, `vec3`, `vec4`, `vec_add`, `vec_sub`, `vec_scale`,
  `vec_length`, `vec_normalize`, `vec_dot` are now thin wrappers over the new
  functions and will be removed in 2.0. Migration: `vec2(x, y)` → `vec(x, y)`,
  `vec_add(a, b)` → `a + b`, `vec_scale(v, s)` → `v * s`,
  `vec_length/normalize/dot` → `length/normalize/dot`.

### Changed

- The vectors returned by `vec2/vec3/vec4` and the old `vec_*` functions are
  now `Vec` objects: `v.x`, `v.y`... work as before, but the components are
  stored as a list (`v[1]`, `v[2]`), so `pairs(v)` no longer yields `"x"`, `"y"`.
  `vec_add`, `vec_sub` and `vec_scale` now use every component (before, `w` was
  dropped) and raise an error when the sizes differ.

## [1.3.0] - 2026-12-11

### Added

- **`pb.run{ load, update, draw, draw_ui, ... }`**: an optional main loop with
  callbacks, written in Lua over the regular API and embedded in the module
  (`src/lua/run.lua`). Options for the window (`title`, `width`, `height`,
  `resizable`, `vsync`, `fullscreen`, `clear_color`), a fixed time step
  (`fixed_dt`), a cap on long frames (`max_dt`) and `resize` / `focus` /
  `quit` callbacks. Unknown fields raise an error; errors in callbacks close
  the window and propagate with a traceback. See `examples/run_demo.lua`.
- **LuaLS addon** (`luals-addon/PudimBasicsGl`): enable it with
  `Lua.workspace.userThirdParty` and the editor offers it in every project that
  requires the module. The hover shows what is inside each object: one
  documented entry per method of `Texture`, `Window`, `Sound`, `SoundGroup`,
  `Font`, `Shader` and `Watcher`, the fields of `Color`, `RendererInfo`
  (`renderer.get_info()`), `RunConfig` and `UiTheme`, and the value of every
  constant (`KEY_*`, `GAMEPAD_*`, `MOUSE_*`, `math.PI`, `renderer.colors.*`).
- `tostring()` of every object shows its state: `Texture(64x64, target)`,
  `Window(800x600 "title", current)`, `Font(24px, line height 28)`,
  `Sound(42.01s, playing, looping, volume 0.5)`, `SoundGroup(volume 0.4, 2 sounds)`,
  `Shader(program 3, from files)`, `Watcher(2 paths, 14 files)`, or
  `...(destroyed)`.
- `docs/api.md`: full API reference (parameters, return values, examples).
- `docs/2.0-evaluation.md` (Portuguese): the breaking changes considered for 2.0
  and what was decided.

### Changed

- **The API is described once, in `api/*.lua`**, and `scripts/gen_api.lua`
  (`make docs`) generates the LuaLS annotations, `docs/api.md` and the API
  tables of both READMEs from it. `tests/test_api.lua` compares the description
  with the compiled module in both directions (functions, methods read from the
  metatables, constant values) and fails when a generated file is out of date
  or a doc/example uses a `pb.*` function that does not exist.
- Annotation types are namespaced: `PudimBasicsGl.Window`, `PudimBasicsGl.Texture`,
  `PudimBasicsGl.Color`... so they do not clash with the user's classes. The
  short names (`Window`, `Texture`...) remain as aliases.
- `pbgl new` points `.luarc.json` at the addon's annotations.
- The LuaRocks package also installs `luals-addon/`.

### Fixed

- Build on macOS (`src/util/fs.c` used `st_mtimespec`, hidden in strict POSIX mode).
- Windows build instructions and CI use MSYS2 UCRT64 (MSYS2 dropped the MINGW64
  GLFW package); the makefile takes the Lua paths from `MINGW_PREFIX`.
- Intermittent crash (about 1 run in 20) when a program that used audio
  exited: the audio engine kept its mixing thread running while Lua unloaded
  the module. The engine now stops when the Lua state closes.
- Documentation that had drifted from the code: `load_with_colorkey` takes
  `r, g, b` (not a hex color); `time.sleep` really sleeps (it was still
  described as a busy-wait); `renderer.get_info()` and `ui.get_theme()` return
  typed tables; `pb.math.PI` / `TAU` / `HALF_PI` were missing from the
  annotations; the Portuguese README had no `pb.math` section and claimed the
  annotations load by themselves; the README referred to `PudimBasicsGl.Window`
  / `PudimBasicsGl.Texture` types that did not exist.

## [1.2.0] - 2026-12-06

### Added

- **UTF-8 text:** fonts bake ASCII, Latin-1, Latin Extended-A, typographic
  punctuation and `€`, so accented text (`"ação"`, `"ñ"`, `"ü"`) draws and
  measures correctly. Other characters draw as `?`. The font atlas grows with
  the font size.
- **Input per frame:** `input.is_key_just_pressed`, `is_key_just_released`,
  `is_key_repeated`, `is_mouse_button_just_pressed`,
  `is_mouse_button_just_released`, `get_scroll()`, and `get_text()` (UTF-8
  typed this frame). Frames are delimited by `window.poll_events()`.
- `input.inject_key`, `inject_mouse_button`, `inject_mouse_position`,
  `inject_scroll`, `inject_text` simulate input (tests, replays, on-screen
  controls).
- Gamepads: `input.get_gamepads`, `is_gamepad_connected`, `get_gamepad_name`,
  `get_gamepad_axis`, `is_gamepad_button_pressed` / `_just_pressed` /
  `_just_released`, and `GAMEPAD_*` constants (ids start at 1).
- More key constants: `KEY_F1`–`KEY_F12`, `KEY_DELETE`, `KEY_INSERT`,
  `KEY_HOME`, `KEY_END`, `KEY_PAGE_UP`, `KEY_PAGE_DOWN`, `KEY_KP_ENTER`,
  `KEY_LEFT_SUPER`, `KEY_RIGHT_SUPER`, `MOUSE_4`, `MOUSE_5`.
- `window.on_resize(win, fn)` and `window.on_focus(win, fn)`, called from
  `window.poll_events()`.
- **Render targets:** `texture.create_target(w, h)`, `renderer.set_target(tex)`
  / `set_target(nil)` and `renderer.get_target()`, to draw into a texture
  (post-processing, minimaps, cached layers).
- `renderer.set_blend_mode("alpha" | "add" | "multiply" | "premultiplied" | "none")`
  and `get_blend_mode()`.
- `texture:set_filter("nearest" | "linear")`, `texture:set_wrap("clamp" | "repeat" | "mirror")`,
  and `texture:draw_quad(points, uvs?, r, g, b, a)` with arbitrary corners and UVs.
- Shapes: `renderer.polygon`, `polygon_filled` (concave shapes are fine),
  `polyline`, `rect_rounded`, `rect_rounded_filled`, `arc`, `arc_filled`.
- Audio: `audio.load(path, { stream = true, group = g })`,
  `audio.new_group()` (volume, pause/resume per group), `sound:set_pan`,
  `get_pan`, `get_duration`, `get_position`, `seek`, `is_streamed`.
- **UI:**
  - `ui.checkbox` and `ui.text_input` (UTF-8, Backspace, Ctrl+V, Enter to submit).
  - Automatic layouts: `ui.begin_layout` / `end_layout` (columns, rows,
    nesting), plus `ui.layout_next` and `ui.spacer`. Widgets without
    coordinates take the next slot.
  - Every widget also accepts an options table, e.g.
    `ui.button{ id = "ok", label = "OK" }`.
  - Keyboard focus: Tab / Shift+Tab, Enter/Space activate, arrows move
    sliders, Esc drops focus. `ui.get_focus`, `set_focus` and `wants_keyboard`.
  - Themes: `ui.set_theme{...}` / `get_theme()` (colors, spacing,
    `corner_radius`).
  - `ui.panel` returns its content area.
- Hot reload:
  - `studio.watch(paths)` returns a watcher; `watcher:poll()` lists the
    changed files.
  - `shader:reload()` and `shader:reload_if_changed()`; on a compile error
    the old program stays in use.
- `studio.make_dir(path)` (creates parents) and `studio.exists(path)`.
- `pbgl new <name>` creates a project whose `game.lua` reloads on save,
  `pbgl run [dir|file]` runs a project, and `pbgl version` prints the version.
  `pbgl` now works on Windows.
- `PudimBasicsGl.VERSION`.
- `window.make_current(win)`, `window.is_current(win)`: several windows can be
  open at once and share textures, fonts and shaders; drawing, input and UI
  target the current window.
- `window.get_framebuffer_size(win)` for exact pixels on HiDPI screens.
- `texture:is_valid()`; `shader:is_valid()` now also reports a lost context.
- `renderer.get_line_width()`, `renderer.get_point_size()`.
- `PudimBasicsGl.set_log_level(level)` / `get_log_level()` and the
  `PB_LOG_LEVEL` environment variable (`none`, `error`, `warn`, `info`, `debug`).
- Experimental macOS build (makefile and development rockspec).
- Development rockspec `rockspecs/pudimbasicsgl-scm-1.rockspec`.
- Test suite in `tests/` (one file per area, `tests/run.lua` runner,
  `PB_TEST_NO_WINDOW=1` for machines without a GPU); CI on Linux with Lua 5.4
  and 5.5, Windows (MSYS2) and macOS; release workflow for version tags.

### Changed

- `input.is_key_pressed` / `is_mouse_button_pressed` / `get_mouse_position`
  use the state tracked from window events, so injected input is seen too.
  Keys held when the window loses focus are released.
- The UI reads the mouse from the per-frame input state. Call
  `window.poll_events()` once per frame, as the examples already do.
- `renderer.enable_blend(false/true)` is now `set_blend_mode("none"/"alpha")`.
- `renderer.finish()` goes back to drawing on the window if a render target
  was left bound.
- The default alpha blending keeps destination alpha correct, which matters
  for render targets.
- Coordinates and sizes of primitives, textures and UI are floats (sub-pixel
  precision) instead of being truncated to integers.
- `set_line_width` above 1 draws lines and outlines as triangles, so any width
  works on every driver; `rect`/`circle` outlines no longer overlap at joints.
- `renderer.init()` returns `true` or `nil, error`, and is optional (the GPU
  objects are also created on first use).
- `shader.create` / `shader.load` errors include the GLSL compiler/linker log.
- `renderer.finish()` also flushes pending texture and text batches.
- `shader:use()` now makes primitives and textures draw with the custom shader
  until `shader:unuse()` (pending batches are flushed at both points). The
  renderer fills `projection`, `pointSize` and `textureSampler` when declared.
  Before, the built-in shader always overrode it.
- `ui.set_font(nil)` clears the UI font.
- Destroying the current window makes another live window current.
- The library no longer prints to stdout; messages go to stderr according to
  the log level (default `warn`, so load/driver info is hidden).
- `time.sleep` really sleeps instead of busy-waiting.
- The module no longer links against liblua on Linux/macOS.

### Fixed

- `audio.shutdown()` with sounds still alive released them after the audio
  engine was gone. Now those sounds become inert and the engine starts again
  on the next `audio.load`.
- Destroying a window and creating another one (or using two windows) broke
  rendering, because GLFW was terminated on every destroy.
- Textures, fonts and shaders garbage-collected after their window was destroyed
  called OpenGL without a context.
- Calling drawing/state functions before creating a window crashed.
- `set_point_size` had no effect.
- `time.get`, `time.update` and `time.sleep` did not work before a window was
  created (`time.sleep` never returned).
- Large batches could split a primitive between two draw calls.
- `studio.list_dir` did not build with MSVC.
- The UI kept using a font after it was destroyed or garbage collected
  (use-after-free); `ui.set_font` now keeps the font alive.
- `examples/shader_demo.lua` never showed its effect.

### Removed

- `scripts/test_preload.sh` (replaced by `tests/`) and outdated copies of the
  examples in `scripts/`.
- Committed `.src.rock` files (they are now attached to GitHub releases).

## [1.0.0-19] and earlier

See the `description.detailed` field of each rockspec in `rockspecs/` and the
git history.
