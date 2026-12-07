# Changelog

All notable changes to PudimBasicsGl are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
versions follow [Semantic Versioning](https://semver.org/) plus a LuaRocks
revision: `MAJOR.MINOR.PATCH-REVISION` (the revision only changes when the
rockspec alone changes). To release, rename `[Unreleased]` to the new version
and run `lua scripts/new_release.lua X.Y.Z-1` (see the script for the steps).

## [Unreleased]

### Fixed

- Build on macOS (`src/util/fs.c` used `st_mtimespec`, hidden in strict POSIX mode).
- Windows build instructions and CI use MSYS2 UCRT64 (MSYS2 dropped the MINGW64
  GLFW package); the makefile takes the Lua paths from `MINGW_PREFIX`.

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
