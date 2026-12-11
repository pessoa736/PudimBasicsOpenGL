-- pb.camera: the 2D camera. See api/README.md.
return {
    name = "camera",
    summary = "2D camera module",
    functions = {
        {
            name = "set_position",
            summary = "Set camera world offset (0,0 = no offset)",
            summary_pt = "Define offset da câmera (0,0 = sem offset)",
            doc = [[
Set the **camera position** (world offset).

At `(0, 0)` the view is identical to no camera.]],
            params = {
                { "x", "number", "X position in world space" },
                { "y", "number", "Y position in world space" },
            },
            example = "pb.camera.set_position(player.x - W/2, player.y - H/2)",
        },
        {
            name = "get_position",
            summary = "Get camera position → x, y",
            summary_pt = "Retorna posição da câmera → x, y",
            doc = "Get the current camera position.",
            returns = {
                { "number", "x", "X position" },
                { "number", "y", "Y position" },
            },
        },
        {
            name = "move",
            summary = "Move camera by delta",
            summary_pt = "Move a câmera por um delta",
            doc = "Move the camera by a **delta** offset.",
            params = {
                { "dx", "number", "Delta X" },
                { "dy", "number", "Delta Y" },
            },
            example = "pb.camera.move(dx * dt, dy * dt)  -- smooth following",
        },
        {
            name = "set_zoom",
            summary = "Set zoom level (1.0 = normal, >1 = zoom in)",
            summary_pt = "Define nível de zoom (1.0 = normal, >1 = zoom in)",
            doc = [[
Set camera **zoom** level.

Values `> 1.0` zoom in, `< 1.0` zoom out. Zoom is applied around
the screen center.]],
            params = {
                { "zoom", "number", "Zoom level (must be `> 0`)" },
            },
            example = "pb.camera.set_zoom(2.0)  -- 2x zoom in",
        },
        {
            name = "get_zoom",
            summary = "Get current zoom level",
            summary_pt = "Retorna nível de zoom atual",
            doc = "Get the current camera zoom level.",
            returns = {
                { "number", "zoom", "Current zoom level" },
            },
        },
        {
            name = "set_rotation",
            summary = "Set rotation in degrees",
            summary_pt = "Define rotação em graus",
            doc = [[
Set camera **rotation** in degrees.

Rotation is applied around the screen center.]],
            params = {
                { "angle", "number", "Rotation angle in degrees" },
            },
        },
        {
            name = "get_rotation",
            summary = "Get rotation in degrees",
            summary_pt = "Retorna rotação em graus",
            doc = "Get camera rotation in degrees.",
            returns = {
                { "number", "angle", "Current rotation angle" },
            },
        },
        {
            name = "look_at",
            summary = "Center camera on world point",
            summary_pt = "Centraliza câmera em ponto do mundo",
            doc = [[
Center the camera on a **world point**.

Sets the position so that `(x, y)` appears at screen center.]],
            params = {
                { "x", "number", "World X to center on" },
                { "y", "number", "World Y to center on" },
                { "screen_width", "integer", "Screen width in pixels" },
                { "screen_height", "integer", "Screen height in pixels" },
            },
            example = "pb.camera.look_at(player.x, player.y, W, H)",
        },
        {
            name = "reset",
            summary = "Reset to defaults (pos=0,0  zoom=1  rot=0)",
            summary_pt = "Reseta para padrões (pos=0,0  zoom=1  rot=0)",
            doc = "**Reset** camera to defaults: `position=(0,0)`, `zoom=1`, `rotation=0`.",
        },
        {
            name = "screen_to_world",
            summary = "Convert screen → world coordinates",
            summary_pt = "Converte coordenadas tela → mundo",
            doc = [[
Convert **screen** coordinates to **world** coordinates.

Uses the last screen size from `renderer.begin()`.]],
            params = {
                { "sx", "number", "Screen X coordinate" },
                { "sy", "number", "Screen Y coordinate" },
            },
            returns = {
                { "number", "wx", "World X coordinate" },
                { "number", "wy", "World Y coordinate" },
            },
            example = [[
local mx, my = pb.input.get_mouse_position()
local wx, wy = pb.camera.screen_to_world(mx, my)]],
        },
        {
            name = "world_to_screen",
            summary = "Convert world → screen coordinates",
            summary_pt = "Converte coordenadas mundo → tela",
            doc = [[
Convert **world** coordinates to **screen** coordinates.

Uses the last screen size from `renderer.begin()`.]],
            params = {
                { "wx", "number", "World X coordinate" },
                { "wy", "number", "World Y coordinate" },
            },
            returns = {
                { "number", "sx", "Screen X coordinate" },
                { "number", "sy", "Screen Y coordinate" },
            },
        },
    },
}
