-- pb.texture: images and render targets. See api/README.md.
return {
    name = "texture",
    summary = "Texture loading and rendering module",
    aliases = {
        {
            name = "TextureFilter",
            doc = "How a texture is sampled when drawn bigger or smaller than its size.",
            values = {
                { '"nearest"', "sharp pixels, for pixel art (default)" },
                { '"linear"', "smooth" },
            },
        },
        {
            name = "TextureWrap",
            doc = "What UVs outside `0..1` show (see `texture:draw_quad`).",
            values = {
                { '"clamp"', "repeat the edge pixels (default)" },
                { '"repeat"', "tile the texture" },
                { '"mirror"', "tile it, mirroring every other copy" },
            },
        },
    },
    classes = {
        {
            name = "Texture",
            metatable = "PudimBasicsGl.Texture",
            instance = "texture",
            doc = [[
An image on the GPU (userdata), made with `pb.texture.load`, `create` or
`create_target`. Freed by the garbage collector or by `destroy()`.

Drawing methods use the current window and batch with the other draws.
After `destroy()` they do nothing. `tostring(texture)` shows its size.]],
            example = [[
local player = assert(pb.texture.load("assets/player.png"))
player:draw(100, 100)                    -- original size
player:draw(100, 100, 64, 64)            -- scaled
player:draw_ex(200, 100, 64, 64, 45)     -- rotated 45 degrees around its center]],
            methods = {
                {
                    name = "draw",
                    summary = "Draw at position",
                    summary_pt = "Desenha na posição",
                    doc = "Draw the texture with its top-left corner at `(x, y)`.",
                    params = {
                        { "x", "number", "Left edge" },
                        { "y", "number", "Top edge" },
                        { "width?", "number", "Drawn width (default: the texture width)" },
                        { "height?", "number", "Drawn height (default: the texture height)" },
                    },
                },
                {
                    name = "draw_tinted",
                    summary = "Draw with color tint",
                    summary_pt = "Desenha com tint",
                    doc = "Draw the texture multiplied by a color (`1, 1, 1` keeps the original colors).",
                    params = {
                        { "x", "number" },
                        { "y", "number" },
                        { "width", "number" },
                        { "height", "number" },
                        { "r", "number", "Red multiplier (`0`–`1`)" },
                        { "g", "number", "Green multiplier" },
                        { "b", "number", "Blue multiplier" },
                        { "a?", "number", "Opacity (default `1`)" },
                    },
                },
                {
                    name = "draw_rotated",
                    summary = "Draw rotated (degrees)",
                    summary_pt = "Desenha rotacionado (graus)",
                    doc = "Draw the texture rotated around its center.",
                    params = {
                        { "x", "number" },
                        { "y", "number" },
                        { "width", "number" },
                        { "height", "number" },
                        { "angle", "number", "Degrees, clockwise on screen" },
                    },
                },
                {
                    name = "draw_ex",
                    summary = "Full control draw",
                    summary_pt = "Desenho com controle total",
                    doc = [[
Draw with rotation around any origin and a tint.

The origin is relative to the drawn size: `0, 0` is the top-left corner,
`0.5, 0.5` (default) the center, `1, 1` the bottom-right corner.]],
                    params = {
                        { "x", "number" },
                        { "y", "number" },
                        { "width", "number" },
                        { "height", "number" },
                        { "angle", "number", "Degrees, clockwise on screen" },
                        { "origin_x?", "number", "Rotation origin, `0`–`1` (default `0.5`)" },
                        { "origin_y?", "number", "Rotation origin, `0`–`1` (default `0.5`)" },
                        { "r?", "number", "Tint (default `1`)" },
                        { "g?", "number" },
                        { "b?", "number" },
                        { "a?", "number" },
                    },
                },
                {
                    name = "draw_region",
                    summary = "Draw sprite sheet region",
                    summary_pt = "Desenha região de sprite sheet",
                    doc = "Draw part of the texture (a sprite sheet frame) into the rectangle `x, y, width, height`.",
                    params = {
                        { "x", "number" },
                        { "y", "number" },
                        { "width", "number" },
                        { "height", "number" },
                        { "src_x", "number", "Left of the region, in texture pixels" },
                        { "src_y", "number", "Top of the region, in texture pixels" },
                        { "src_width", "number" },
                        { "src_height", "number" },
                    },
                    example = [[
-- 4 frames of 32x32 side by side
local frame = math.floor(pb.time.get() * 8) % 4
sheet:draw_region(x, y, 64, 64, frame * 32, 0, 32, 32)]],
                },
                {
                    name = "draw_region_ex",
                    summary = "Region with rotation/tint",
                    summary_pt = "Região com rotação/tint",
                    doc = "`draw_region` with the rotation, origin and tint of `draw_ex`.",
                    params = {
                        { "x", "number" },
                        { "y", "number" },
                        { "width", "number" },
                        { "height", "number" },
                        { "src_x", "number" },
                        { "src_y", "number" },
                        { "src_width", "number" },
                        { "src_height", "number" },
                        { "angle?", "number", "Degrees (default `0`)" },
                        { "origin_x?", "number", "Default `0.5`" },
                        { "origin_y?", "number", "Default `0.5`" },
                        { "r?", "number" },
                        { "g?", "number" },
                        { "b?", "number" },
                        { "a?", "number" },
                    },
                },
                {
                    name = "draw_quad",
                    summary = "Draw any 4 corners with any UVs",
                    summary_pt = "Desenha 4 cantos quaisquer com UVs quaisquer",
                    doc = [[
Draw the texture on any four-sided shape (skew, perspective tricks, tiling).

`points = {x1,y1, x2,y2, x3,y3, x4,y4}` in order around the shape (e.g.
top-left, top-right, bottom-right, bottom-left) and `uvs` the matching
texture coordinates in `0..1` (default: the whole texture). UVs above `1`
tile the texture when its wrap is `"repeat"`.]],
                    params = {
                        { "points", "number[]", "8 numbers" },
                        { "uvs?", "number[]", "8 numbers" },
                        { "r?", "number" },
                        { "g?", "number" },
                        { "b?", "number" },
                        { "a?", "number" },
                    },
                },
                {
                    name = "get_size",
                    summary = "Get width, height",
                    summary_pt = "Retorna largura e altura",
                    doc = "Size in pixels (`nil, nil` after `destroy()`).",
                    returns = {
                        { "integer", "width" },
                        { "integer", "height" },
                    },
                },
                {
                    name = "get_width",
                    summary = "Get width",
                    summary_pt = "Retorna largura",
                    doc = "Width in pixels (`0` after `destroy()`).",
                    returns = {
                        { "integer", "width" },
                    },
                },
                {
                    name = "get_height",
                    summary = "Get height",
                    summary_pt = "Retorna altura",
                    doc = "Height in pixels (`0` after `destroy()`).",
                    returns = {
                        { "integer", "height" },
                    },
                },
                {
                    name = "set_filter",
                    summary = "Pixel-art or smooth scaling",
                    summary_pt = "Escala pixel art ou suave",
                    doc = "Choose how the texture looks when scaled.",
                    params = {
                        { "filter", "TextureFilter" },
                    },
                },
                {
                    name = "set_wrap",
                    summary = "What UVs outside 0..1 show",
                    summary_pt = "O que UVs fora de 0..1 mostram",
                    doc = "Choose what UVs outside `0..1` show.",
                    params = {
                        { "wrap", "TextureWrap" },
                    },
                },
                {
                    name = "is_valid",
                    summary = "`false` after `destroy()` or once all windows are gone",
                    summary_pt = "`false` depois de `destroy()` ou quando todas as janelas fecharam",
                    doc = "`false` after `destroy()` or once every window it could be drawn in is gone.",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "is_target",
                    summary = "`true` for render targets",
                    summary_pt = "`true` para render targets",
                    doc = "`true` for textures made with `pb.texture.create_target`.",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "destroy",
                    summary = "Free texture resources",
                    summary_pt = "Libera recursos da textura",
                    doc = "Free the GPU memory now instead of waiting for the garbage collector.",
                },
            },
        },
    },
    functions = {
        {
            name = "load",
            summary = "Load texture from file (PNG, JPG, BMP, TGA)",
            summary_pt = "Carrega textura de arquivo (PNG, JPG, BMP, TGA)",
            doc = [[
Load a texture from an image file.

Supports **PNG**, **JPG**, **BMP**, **TGA** and other formats via `stb_image`.

Returns `nil, error_string` on failure (does **not** throw).]],
            params = {
                { "filepath", "string", "Path to the image file" },
            },
            returns = {
                { "Texture?", "texture", "The loaded texture, or `nil` on failure" },
                { "string?", "error", "Error message if loading failed" },
            },
            overloads = {
                "fun(self: PudimBasicsGl.texture, filepath: string): Texture?",
            },
            example = [[
local tex, err = pb.texture.load("assets/player.png")
if not tex then print("Error: " .. err) end]],
        },
        {
            name = "load_with_colorkey",
            summary = "Load texture and make a specific color transparent",
            summary_pt = "Carrega textura e torna uma cor (r, g, b) transparente",
            doc = [[
Load a texture with **chroma key** transparency.

Pixels matching the `(r, g, b)` color are made fully transparent.
Useful for sprite sheets that use a solid background color instead of alpha.]],
            params = {
                { "filepath", "string", "Path to the image file" },
                { "r", "integer", "Red component of the chroma key (`0`–`255`)" },
                { "g", "integer", "Green component of the chroma key (`0`–`255`)" },
                { "b", "integer", "Blue component of the chroma key (`0`–`255`)" },
            },
            returns = {
                { "Texture?", "texture", "The loaded texture, or `nil` on failure" },
                { "string?", "error", "Error message if loading failed" },
            },
            overloads = {
                "fun(self: PudimBasicsGl.texture, filepath: string, r: integer, g: integer, b: integer): Texture?",
            },
            example = [[
-- Make magenta (255, 0, 255) pixels transparent
local tex = pb.texture.load_with_colorkey("sprite.bmp", 255, 0, 255)]],
        },
        {
            name = "create",
            summary = "Create texture with optional RGBA data",
            summary_pt = "Cria textura com dados RGBA opcionais",
            doc = "Create an **empty texture** with optional RGBA pixel data.",
            params = {
                { "width", "integer", "Texture width in pixels" },
                { "height", "integer", "Texture height in pixels" },
                { "data?", "integer[]", "Optional array of RGBA bytes (`width * height * 4` values, each `0`–`255`)" },
            },
            returns = {
                { "Texture?", "texture", "The created texture, or `nil` on failure" },
                { "string?", "error", "Error message if creation failed" },
            },
            overloads = {
                "fun(self: PudimBasicsGl.texture, width: integer, height: integer, data?: integer[]): Texture?",
            },
            example = [[
-- Create a 2x2 red/blue checkerboard
local data = {
    255,0,0,255,   0,0,255,255,
    0,0,255,255,   255,0,0,255,
}
local tex = pb.texture.create(2, 2, data)]],
        },
        {
            name = "flush",
            summary = "Flush pending texture draws",
            summary_pt = "Faz flush de desenhos de textura pendentes",
            doc = [[
Flush pending texture draws to the GPU.

Normally handled automatically by batch switching.]],
        },
        {
            name = "create_target",
            summary = "Create an empty texture to draw into (`renderer.set_target`)",
            summary_pt = "Cria uma textura vazia para desenhar nela (`renderer.set_target`)",
            doc = [[
Create an empty, transparent texture you can draw into with
`pb.renderer.set_target`. Like loaded images, row 0 is the top.]],
            params = {
                { "width", "integer" },
                { "height", "integer" },
            },
            returns = {
                { "Texture?", "texture" },
                { "string?", "error" },
            },
        },
    },
}
