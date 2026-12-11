-- pb.input: keyboard, mouse and gamepad input. See api/README.md.
return {
    name = "input",
    summary = "Keyboard, mouse and gamepad input",
    constants = {
        "Key constants (GLFW key codes)",
        { "KEY_SPACE", 32, "Space key" },
        { "KEY_ESCAPE", 256, "Escape key" },
        { "KEY_ENTER", 257, "Enter/Return key" },
        { "KEY_TAB", 258, "Tab key" },
        { "KEY_BACKSPACE", 259, "Backspace key" },
        "Arrow keys",
        { "KEY_UP", 265, "Up arrow" },
        { "KEY_DOWN", 264, "Down arrow" },
        { "KEY_LEFT", 263, "Left arrow" },
        { "KEY_RIGHT", 262, "Right arrow" },
        "Letter keys (A-Z)",
        { "KEY_A", 65 },
        { "KEY_B", 66 },
        { "KEY_C", 67 },
        { "KEY_D", 68 },
        { "KEY_E", 69 },
        { "KEY_F", 70 },
        { "KEY_G", 71 },
        { "KEY_H", 72 },
        { "KEY_I", 73 },
        { "KEY_J", 74 },
        { "KEY_K", 75 },
        { "KEY_L", 76 },
        { "KEY_M", 77 },
        { "KEY_N", 78 },
        { "KEY_O", 79 },
        { "KEY_P", 80 },
        { "KEY_Q", 81 },
        { "KEY_R", 82 },
        { "KEY_S", 83 },
        { "KEY_T", 84 },
        { "KEY_U", 85 },
        { "KEY_V", 86 },
        { "KEY_W", 87 },
        { "KEY_X", 88 },
        { "KEY_Y", 89 },
        { "KEY_Z", 90 },
        "Number keys (0-9)",
        { "KEY_0", 48 },
        { "KEY_1", 49 },
        { "KEY_2", 50 },
        { "KEY_3", 51 },
        { "KEY_4", 52 },
        { "KEY_5", 53 },
        { "KEY_6", 54 },
        { "KEY_7", 55 },
        { "KEY_8", 56 },
        { "KEY_9", 57 },
        "Function keys (F1-F12)",
        { "KEY_F1", 290 },
        { "KEY_F2", 291 },
        { "KEY_F3", 292 },
        { "KEY_F4", 293 },
        { "KEY_F5", 294 },
        { "KEY_F6", 295 },
        { "KEY_F7", 296 },
        { "KEY_F8", 297 },
        { "KEY_F9", 298 },
        { "KEY_F10", 299 },
        { "KEY_F11", 300 },
        { "KEY_F12", 301 },
        "Editing / navigation keys",
        { "KEY_DELETE", 261 },
        { "KEY_INSERT", 260 },
        { "KEY_HOME", 268 },
        { "KEY_END", 269 },
        { "KEY_PAGE_UP", 266 },
        { "KEY_PAGE_DOWN", 267 },
        { "KEY_KP_ENTER", 335, "Keypad Enter" },
        { "KEY_LEFT_SUPER", 343, "Left Windows/Command key" },
        { "KEY_RIGHT_SUPER", 347, "Right Windows/Command key" },
        "Modifier keys",
        { "KEY_LEFT_SHIFT", 340, "Left Shift" },
        { "KEY_RIGHT_SHIFT", 344, "Right Shift" },
        { "KEY_LEFT_CTRL", 341, "Left Control" },
        { "KEY_RIGHT_CTRL", 345, "Right Control" },
        { "KEY_LEFT_ALT", 342, "Left Alt" },
        { "KEY_RIGHT_ALT", 346, "Right Alt" },
        "Mouse button constants",
        { "MOUSE_LEFT", 0, "Left mouse button" },
        { "MOUSE_RIGHT", 1, "Right mouse button" },
        { "MOUSE_MIDDLE", 2, "Middle mouse button" },
        { "MOUSE_4", 3, "Extra mouse button (back)" },
        { "MOUSE_5", 4, "Extra mouse button (forward)" },
        "Gamepad buttons (Xbox names; PlayStation aliases)",
        { "GAMEPAD_A", 0 },
        { "GAMEPAD_B", 1 },
        { "GAMEPAD_X", 2 },
        { "GAMEPAD_Y", 3 },
        { "GAMEPAD_CROSS", 0 },
        { "GAMEPAD_CIRCLE", 1 },
        { "GAMEPAD_SQUARE", 2 },
        { "GAMEPAD_TRIANGLE", 3 },
        { "GAMEPAD_LEFT_BUMPER", 4 },
        { "GAMEPAD_RIGHT_BUMPER", 5 },
        { "GAMEPAD_BACK", 6 },
        { "GAMEPAD_START", 7 },
        { "GAMEPAD_GUIDE", 8 },
        { "GAMEPAD_LEFT_THUMB", 9 },
        { "GAMEPAD_RIGHT_THUMB", 10 },
        { "GAMEPAD_DPAD_UP", 11 },
        { "GAMEPAD_DPAD_RIGHT", 12 },
        { "GAMEPAD_DPAD_DOWN", 13 },
        { "GAMEPAD_DPAD_LEFT", 14 },
        "Gamepad axes (sticks -1..1, triggers -1 released .. 1 fully pressed)",
        { "GAMEPAD_AXIS_LEFT_X", 0 },
        { "GAMEPAD_AXIS_LEFT_Y", 1 },
        { "GAMEPAD_AXIS_RIGHT_X", 2 },
        { "GAMEPAD_AXIS_RIGHT_Y", 3 },
        { "GAMEPAD_AXIS_LEFT_TRIGGER", 4 },
        { "GAMEPAD_AXIS_RIGHT_TRIGGER", 5 },
    },
    functions = {
        {
            name = "is_key_pressed",
            summary = "Check if a key is currently held down",
            summary_pt = "Verifica se uma tecla está pressionada",
            doc = "Check if a key is **currently held down**.",
            params = {
                { "key", "integer", "Key constant (e.g. `pb.input.KEY_SPACE`)" },
            },
            returns = {
                { "boolean", "pressed", "`true` if the key is held down" },
            },
            example = [[
if pb.input.is_key_pressed(pb.input.KEY_W) then
    player.y = player.y - speed * dt
end]],
        },
        {
            name = "is_key_released",
            summary = "Check if a key is not held down",
            summary_pt = "Verifica se uma tecla não está pressionada",
            doc = "Check if a key is **not** pressed (released).",
            params = {
                { "key", "integer", "Key constant (e.g. `pb.input.KEY_W`)" },
            },
            returns = {
                { "boolean", "released", "`true` if the key is not held down" },
            },
        },
        {
            name = "is_mouse_button_pressed",
            summary = "Check if a mouse button is held down",
            summary_pt = "Verifica se um botão do mouse está pressionado",
            doc = "Check if a mouse button is **currently held down**.",
            params = {
                { "button", "integer", "Mouse button constant (e.g. `pb.input.MOUSE_LEFT`)" },
            },
            returns = {
                { "boolean", "pressed", "`true` if the button is held down" },
            },
            example = [[
if pb.input.is_mouse_button_pressed(pb.input.MOUSE_LEFT) then
    -- shoot!
end]],
        },
        {
            name = "get_mouse_position",
            summary = "Get cursor position (x, y)",
            summary_pt = "Retorna posição do cursor (x, y)",
            doc = "Get the **mouse cursor position** relative to the window.",
            returns = {
                { "number", "x", "Cursor X position in pixels" },
                { "number", "y", "Cursor Y position in pixels" },
            },
            example = "local mx, my = pb.input.get_mouse_position()",
        },
        {
            name = "set_mouse_position",
            summary = "Set cursor position",
            summary_pt = "Define posição do cursor",
            doc = "Set the mouse cursor position within the window.",
            params = {
                { "x", "number", "X position in pixels" },
                { "y", "number", "Y position in pixels" },
            },
        },
        {
            name = "set_cursor_visible",
            summary = "Show/hide the cursor",
            summary_pt = "Mostra/esconde o cursor",
            doc = "Show or hide the mouse cursor.",
            params = {
                { "visible", "boolean", "`true` to show the cursor, `false` to hide it" },
            },
        },
        {
            name = "set_cursor_locked",
            summary = "Lock/unlock cursor (FPS-style)",
            summary_pt = "Trava/destrava cursor (estilo FPS)",
            doc = [[
Lock or unlock the mouse cursor (for **FPS-style** camera control).

When locked, the cursor is hidden and mouse movement reports raw deltas.]],
            params = {
                { "locked", "boolean", "`true` to lock (disable) the cursor, `false` to unlock" },
            },
        },
        {
            name = "is_key_just_pressed",
            summary = "`true` only in the frame the key went down",
            summary_pt = "`true` só no frame em que a tecla desceu",
            doc = "`true` only in the frame the key went down (menus, jumping, toggles).",
            params = {
                { "key", "integer" },
            },
            returns = {
                { "boolean" },
            },
            example = "if pb.input.is_key_just_pressed(pb.input.KEY_SPACE) then player:jump() end",
        },
        {
            name = "is_key_just_released",
            summary = "`true` only in the frame the key went up",
            summary_pt = "`true` só no frame em que a tecla subiu",
            doc = "`true` only in the frame the key went up.",
            params = {
                { "key", "integer" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "is_key_repeated",
            summary = "Went down or was auto-repeated by the OS this frame",
            summary_pt = "Desceu ou foi repetida pelo sistema neste frame",
            doc = [[
`true` when the key went down **or** the OS repeated it this frame (holding
a key in a text field / menu navigation).]],
            params = {
                { "key", "integer" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "is_mouse_button_just_pressed",
            summary = "`true` only in the frame the button went down",
            summary_pt = "`true` só no frame em que o botão desceu",
            doc = "`true` only in the frame the mouse button went down.",
            params = {
                { "button", "integer" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "is_mouse_button_just_released",
            summary = "`true` only in the frame the button went up",
            summary_pt = "`true` só no frame em que o botão subiu",
            doc = "`true` only in the frame the mouse button went up.",
            params = {
                { "button", "integer" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "get_scroll",
            summary = "Wheel/touchpad movement this frame (dx, dy)",
            summary_pt = "Movimento da roda/touchpad neste frame (dx, dy)",
            doc = "Mouse wheel / touchpad movement this frame (`dy > 0` = scrolled up).",
            returns = {
                { "number", "dx" },
                { "number", "dy" },
            },
        },
        {
            name = "get_text",
            summary = "UTF-8 text typed this frame",
            summary_pt = "Texto UTF-8 digitado neste frame",
            doc = [[
Text typed this frame, as UTF-8 (`""` if none). Respects the keyboard
layout, dead keys and IME, unlike key codes.]],
            returns = {
                { "string", "text" },
            },
        },
        {
            name = "inject_key",
            summary = "Simulate a key event (tests, replays, on-screen controls)",
            summary_pt = "Simula uma tecla (testes, replays, controles na tela)",
            doc = [[
Simulate a key event on the current window (tests, replays, virtual
controls). `down` may also be `"press"`, `"release"` or `"repeat"`.]],
            params = {
                { "key", "integer" },
                { "down", "boolean|\"press\"|\"release\"|\"repeat\"" },
            },
        },
        {
            name = "inject_mouse_button",
            summary = "Simulate a mouse button event",
            summary_pt = "Simula um botão do mouse",
            doc = "Simulate a mouse button event.",
            params = {
                { "button", "integer" },
                { "down", "boolean|\"press\"|\"release\"" },
            },
        },
        {
            name = "inject_mouse_position",
            summary = "Simulate the mouse moving to (x, y)",
            summary_pt = "Simula o mouse indo para (x, y)",
            doc = [[
Simulate the mouse moving to (x, y) in window coordinates (until the real
mouse moves).]],
            params = {
                { "x", "number" },
                { "y", "number" },
            },
        },
        {
            name = "inject_scroll",
            summary = "Simulate wheel movement",
            summary_pt = "Simula a rodinha do mouse",
            doc = "Simulate wheel movement.",
            params = {
                { "dx", "number" },
                { "dy?", "number" },
            },
        },
        {
            name = "inject_text",
            summary = "Simulate typed text (UTF-8)",
            summary_pt = "Simula texto digitado (UTF-8)",
            doc = "Simulate typed text (UTF-8).",
            params = {
                { "text", "string" },
            },
        },
        {
            name = "get_gamepads",
            summary = "Ids of connected gamepads (starting at 1)",
            summary_pt = "Ids dos gamepads conectados (a partir de 1)",
            doc = "Ids of the connected gamepads (joysticks with a known mapping).",
            returns = {
                { "integer[]", "ids" },
            },
        },
        {
            name = "is_gamepad_connected",
            summary = "Check if a gamepad is connected",
            summary_pt = "Verifica se um gamepad está conectado",
            params = {
                { "id?", "integer", "Gamepad id (default 1)" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "get_gamepad_name",
            summary = "Gamepad name, or `nil`",
            summary_pt = "Nome do gamepad, ou `nil`",
            params = {
                { "id?", "integer" },
            },
            returns = {
                { "string?", "name" },
            },
        },
        {
            name = "get_gamepad_axis",
            summary = "Stick/trigger value (-1..1)",
            summary_pt = "Valor de analógico/gatilho (-1..1)",
            doc = [[
Axis value: sticks `-1..1` (y down is positive), triggers `-1..1`.
Returns `0` when the gamepad is not connected.]],
            params = {
                { "id", "integer" },
                { "axis", "integer", "`GAMEPAD_AXIS_*`" },
            },
            returns = {
                { "number" },
            },
            example = [[
local x = pb.input.get_gamepad_axis(1, pb.input.GAMEPAD_AXIS_LEFT_X)
if math.abs(x) > 0.2 then player.x = player.x + x * speed * dt end]],
        },
        {
            name = "is_gamepad_button_pressed",
            summary = "Gamepad buttons",
            summary_pt = "Botões do gamepad",
            params = {
                { "id", "integer" },
                { "button", "integer", "`GAMEPAD_*`" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "is_gamepad_button_just_pressed",
            summary_pt = "`true` só no frame em que o botão do gamepad desceu",
            doc = "`true` only in the frame the button went down.",
            params = {
                { "id", "integer" },
                { "button", "integer" },
            },
            returns = {
                { "boolean" },
            },
        },
        {
            name = "is_gamepad_button_just_released",
            summary_pt = "`true` só no frame em que o botão do gamepad subiu",
            doc = "`true` only in the frame the button went up.",
            params = {
                { "id", "integer" },
                { "button", "integer" },
            },
            returns = {
                { "boolean" },
            },
        },
    },
}
