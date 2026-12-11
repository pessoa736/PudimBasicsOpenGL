-- pb.run{ load, update, draw, ... }: the optional main loop (src/lua/run.lua)
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

T.check("pb.run is a function", type(pb.run) == "function")

-- ── Config validation (no window is created) ───────────────────────────────

local function run_error(config)
    local ok, err = pcall(pb.run, config)
    return not ok and tostring(err) or nil
end

T.check("rejects a non-table", (run_error(42) or ""):find("expects a table", 1, true))
T.check("rejects unknown fields (typos)", (run_error({ updat = function() end }) or ""):find("unknown field 'updat'", 1, true))
T.check("rejects a callback that is not a function", (run_error({ update = 1 }) or ""):find("'update' must be a function", 1, true))
T.check("rejects a non-positive size", (run_error({ width = 0 }) or ""):find("'width' must be positive", 1, true))
T.check("rejects a bad clear_color", (run_error({ clear_color = "black" }) or ""):find("clear_color", 1, true))
T.check("rejects a non-positive fixed_dt", (run_error({ fixed_dt = 0 }) or ""):find("fixed_dt", 1, true))

if T.no_window then
    print("  SKIP: the loop itself needs an OpenGL window (PB_TEST_NO_WINDOW=1)")
    T.finish()
end

-- ── The loop ───────────────────────────────────────────────────────────────

local calls = { load = 0, update = 0, draw = 0, draw_ui = 0, quit = 0 }
local window, sizes_ok, dts_ok = nil, true, true
local order = {}

pb.run {
    title = "pb.run test", width = 320, height = 200,
    clear_color = { 0, 0, 0, 1 },
    load = function(win)
        calls.load = calls.load + 1
        window = win
        order[#order + 1] = "load"
    end,
    update = function(dt)
        calls.update = calls.update + 1
        if type(dt) ~= "number" or dt < 0 or dt > 0.25 then dts_ok = false end
        if calls.update == 5 then pb.window.close(window) end
    end,
    draw = function(w, h)
        calls.draw = calls.draw + 1
        if math.type(w) ~= "integer" or math.type(h) ~= "integer" or w <= 0 or h <= 0 then sizes_ok = false end
        pb.renderer.rect_filled(0, 0, 10, 10, 1, 0, 0)
    end,
    draw_ui = function()
        calls.draw_ui = calls.draw_ui + 1
    end,
    quit = function()
        calls.quit = calls.quit + 1
        order[#order + 1] = "quit"
    end,
}

T.check("load runs once and gets the window", calls.load == 1 and window ~= nil)
T.check("update runs every frame until the window closes", calls.update == 5, calls.update)
T.check("draw and draw_ui run every frame", calls.draw == 5 and calls.draw_ui == 5,
    calls.draw .. " / " .. calls.draw_ui)
T.check("draw gets the framebuffer size (integers)", sizes_ok)
T.check("dt is a number between 0 and max_dt", dts_ok)
T.check("quit runs once, after load", calls.quit == 1 and order[1] == "load" and order[2] == "quit")
T.check("the window is destroyed when run returns", tostring(window) == "Window(destroyed)", tostring(window))

-- fixed_dt: update always gets the fixed step
local fixed_ok, steps, frames = true, 0, 0
pb.run {
    width = 160, height = 120, fixed_dt = 1 / 240, clear_color = false,
    load = function(win) window = win end,
    update = function(dt)
        steps = steps + 1
        if dt ~= 1 / 240 then fixed_ok = false end
    end,
    draw = function()
        frames = frames + 1
        if frames == 10 then pb.window.close(window) end
    end,
}
T.check("fixed_dt: update always gets the fixed step", fixed_ok)
T.check("fixed_dt: several frames ran", frames == 10, frames)

-- errors propagate with a traceback and free the window
local ok, err = pcall(pb.run, {
    width = 160, height = 120,
    load = function(win) window = win end,
    update = function() error("boom in update") end,
})
T.check("an error in a callback propagates", not ok and tostring(err):find("boom in update", 1, true) ~= nil, err)
T.check("the error carries a traceback", tostring(err):find("stack traceback", 1, true) ~= nil)
T.check("the window is destroyed after an error", tostring(window) == "Window(destroyed)", tostring(window))

local again = pb.window.create(100, 100, "after pb.run")
T.check("a new window can be created afterwards", again ~= nil)
if again then pb.window.destroy(again) end

T.finish()
