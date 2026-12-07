-- UI, render targets, shapes and per-frame input demo
-- Run with: lua examples/ui_demo.lua (after running make)
--
-- Left: a settings panel built with an automatic layout (sliders, checkbox,
-- text input, buttons). Tab / Shift+Tab move the keyboard focus.
-- Right: a low-resolution scene drawn into a render target and scaled up.
-- Space (just pressed) switches the blend mode of the particles.

package.cpath = "./?.so;" .. package.cpath
local pb = require("PudimBasicsGl")

local W, H = 960, 560
local window = assert(pb.window.create(W, H, "PudimBasicsGl - UI demo"))
assert(pb.renderer.init())

local FONTS = {
    "/usr/share/fonts/noto/NotoSans-Regular.ttf",
    "/usr/share/fonts/TTF/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "C:/Windows/Fonts/arial.ttf",
}
local font
for _, path in ipairs(FONTS) do
    font = pb.text.load(path, 16)
    if font then break end
end
if not font then print("No system font found: the UI will draw without text") end
pb.ui.set_font(font)
pb.ui.set_theme{ corner_radius = 4, accent = { 1.0, 0.75, 0.3, 1 } }

-- Settings edited by the UI
local settings = { speed = 1.0, size = 6, trails = true, name = "Pudim", count = 40 }
local blend_modes = { "add", "alpha", "multiply" }
local blend_index = 1

-- Low-resolution scene rendered into a texture, scaled up without blur
local canvas = assert(pb.texture.create_target(240, 180))
canvas:set_filter("nearest")

local particles = {}
local function reset_particles()
    particles = {}
    for i = 1, settings.count do
        particles[i] = { a = math.random() * math.pi * 2, r = 20 + math.random() * 60, s = 0.5 + math.random() }
    end
end
reset_particles()

local t = 0
while not pb.window.should_close(window) do
    pb.time.update()
    pb.window.poll_events()
    local dt = pb.time.delta()
    t = t + dt * settings.speed

    if pb.input.is_key_just_pressed(pb.input.KEY_ESCAPE) and not pb.ui.wants_keyboard() then
        pb.window.close(window)
    end
    if pb.input.is_key_just_pressed(pb.input.KEY_SPACE) and not pb.ui.wants_keyboard() then
        blend_index = blend_index % #blend_modes + 1
    end

    local fw, fh = pb.window.get_framebuffer_size(window)
    pb.renderer.clear(0.08, 0.08, 0.1, 1)
    pb.renderer.begin(fw, fh)

    -- 1) Scene into the render target
    pb.renderer.set_target(canvas)
    pb.renderer.clear(0.05, 0.05, 0.12, 1)
    pb.renderer.set_blend_mode(blend_modes[blend_index])
    for _, p in ipairs(particles) do
        local a = p.a + t * p.s
        local x, y = 120 + math.cos(a) * p.r, 90 + math.sin(a) * p.r * 0.7
        pb.renderer.circle_filled(x, y, settings.size, 0.9, 0.4, 0.2, 0.6)
        if settings.trails then
            pb.renderer.arc(120, 90, p.r, math.deg(a) - 30, math.deg(a), 0.9, 0.6, 0.3, 0.4)
        end
    end
    pb.renderer.set_blend_mode("alpha")
    -- a concave star
    local star = {}
    for i = 0, 9 do
        local r = (i % 2 == 0) and 22 or 9
        local a = i / 10 * math.pi * 2 - math.pi / 2 + t * 0.5
        star[#star + 1] = 120 + math.cos(a) * r
        star[#star + 1] = 90 + math.sin(a) * r
    end
    pb.renderer.polygon_filled(star, 1, 0.85, 0.3, 1)
    pb.renderer.set_target(nil)

    -- 2) Scaled-up canvas on the right half
    local view_x, view_y, view_w, view_h = 320, 20, fw - 340, fh - 40
    canvas:draw(view_x, view_y, view_w, view_h)
    pb.renderer.rect_rounded(view_x - 2, view_y - 2, view_w + 4, view_h + 4, 6, 0.4, 0.4, 0.5, 1)

    -- 3) UI on the left
    pb.renderer.begin_ui(fw, fh)
    pb.ui.begin_frame()
    local cx, cy, cw = pb.ui.panel("Configurações", 20, 20, 280, fh - 40)
    pb.ui.begin_layout(cx, cy, cw, { spacing = 8 })
    pb.ui.label("Olá, " .. settings.name .. "!")
    settings.name = pb.ui.text_input{ id = "name", text = settings.name, placeholder = "Seu nome", max_length = 24 }
    settings.speed = pb.ui.slider{ id = "speed", label = "Velocidade", value = settings.speed, min = 0, max = 3 }
    settings.size = pb.ui.slider{ id = "size", label = "Tamanho", value = settings.size, min = 1, max = 12, step = 1 }
    settings.trails = pb.ui.checkbox{ id = "trails", label = "Rastros", checked = settings.trails }
    pb.ui.label("Blend: " .. blend_modes[blend_index] .. " (Espaço troca)")
    pb.ui.begin_layout(nil, nil, nil, { direction = "row", columns = 2 })
    if pb.ui.button("more", "+10") then settings.count = settings.count + 10; reset_particles() end
    if pb.ui.button("reset", "Reiniciar") then settings.count = 40; reset_particles() end
    pb.ui.end_layout()
    pb.ui.spacer(4)
    pb.ui.label(string.format("%d partículas · %.0f FPS", #particles, pb.time.fps()))
    pb.ui.label("Tab: foco · Esc: sair")
    pb.ui.end_layout()
    pb.ui.end_frame()
    pb.renderer.end_ui()

    pb.renderer.finish()
    pb.window.swap_buffers(window)
end

pb.window.destroy(window)
