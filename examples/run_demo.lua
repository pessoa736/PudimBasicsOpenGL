-- pb.run demo: the optional main loop with callbacks.
-- Move the square with the arrow keys / WASD, Space changes its color,
-- Escape quits. The physics runs at a fixed 120 Hz step.

package.cpath = "./?.so;" .. package.cpath
local pb = require("PudimBasicsGl")

local input = pb.input
local colors = { pb.renderer.colors.ORANGE, pb.renderer.colors.CYAN, pb.renderer.colors.MAGENTA }

local window
local player = { x = 100, y = 100, vx = 0, vy = 0, color = 1 }
local SPEED, FRICTION = 1400, 8

local function axis(negative_keys, positive_keys)
    local value = 0
    for _, key in ipairs(negative_keys) do if input.is_key_pressed(key) then value = value - 1 end end
    for _, key in ipairs(positive_keys) do if input.is_key_pressed(key) then value = value + 1 end end
    return value
end

pb.run {
    title = "pb.run demo",
    width = 800,
    height = 600,
    fixed_dt = 1 / 120,
    clear_color = { 0.08, 0.08, 0.1 },

    load = function(win)
        window = win
        print("window:", win)
    end,

    update = function(dt)
        if input.is_key_pressed(input.KEY_ESCAPE) then pb.window.close(window) end
        local ax = axis({ input.KEY_LEFT, input.KEY_A }, { input.KEY_RIGHT, input.KEY_D })
        local ay = axis({ input.KEY_UP, input.KEY_W }, { input.KEY_DOWN, input.KEY_S })
        player.vx = player.vx + (ax * SPEED - player.vx * FRICTION) * dt
        player.vy = player.vy + (ay * SPEED - player.vy * FRICTION) * dt
        player.x = player.x + player.vx * dt
        player.y = player.y + player.vy * dt
    end,

    draw = function(w, h)
        -- just_pressed is per frame, so it belongs here rather than in the
        -- fixed-step update (which may run 0 or 2 times in a frame)
        if input.is_key_just_pressed(input.KEY_SPACE) then
            player.color = player.color % #colors + 1
        end
        player.x = pb.math.clamp(player.x, 0, w - 48)
        player.y = pb.math.clamp(player.y, 0, h - 48)
        pb.renderer.rect_rounded_filled(player.x, player.y, 48, 48, 10, colors[player.color])
    end,

    draw_ui = function(w, h)
        pb.renderer.rect_filled(0, h - 28, w, 28, 0, 0, 0, 0.5)
        pb.renderer.rect_filled(8, h - 20, math.min(pb.time.fps(), 240) / 240 * 200, 12, 0.3, 0.8, 0.4)
    end,

    resize = function(w, h)
        print("resized to", w, h)
    end,

    quit = function()
        print("bye")
    end,
}
