-- pb.run{ load, update, draw, ... }: an optional main loop written in Lua on
-- top of the regular API. Embedded in the C module (src/lua/run_lua.h is
-- generated from this file by scripts/embed_lua.lua; `make` does it).
--
-- The chunk receives the module table and returns the run function.
local pb = ...

local DEFAULT_CLEAR = { 0.1, 0.1, 0.12, 1 }

-- Expected type of every config field ("function" fields are callbacks)
local FIELDS = {
    title = "string", width = "number", height = "number",
    resizable = "boolean", vsync = "boolean", fullscreen = "boolean",
    clear_color = "color", fixed_dt = "number", max_dt = "number",
    load = "function", update = "function", draw = "function", draw_ui = "function",
    resize = "function", focus = "function", quit = "function",
}

local function check_config(config)
    if type(config) ~= "table" then
        error("pb.run expects a table, got " .. type(config), 3)
    end
    for key, value in pairs(config) do
        local expected = FIELDS[key]
        if not expected then
            error("pb.run: unknown field '" .. tostring(key) .. "'", 3)
        end
        if expected == "color" then
            if value ~= false and type(value) ~= "table" then
                error("pb.run: 'clear_color' must be a color table or false", 3)
            end
        elseif type(value) ~= expected then
            error("pb.run: '" .. key .. "' must be a " .. expected .. ", got " .. type(value), 3)
        end
    end
    for _, key in ipairs({ "width", "height" }) do
        if config[key] and config[key] < 1 then error("pb.run: '" .. key .. "' must be positive", 3) end
    end
    if config.fixed_dt and config.fixed_dt <= 0 then error("pb.run: 'fixed_dt' must be positive", 3) end
    if config.max_dt and config.max_dt <= 0 then error("pb.run: 'max_dt' must be positive", 3) end
end

-- r, g, b, a of {r=, g=, b=, a=} or {r, g, b, a}
local function unpack_color(c)
    return c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0, c.a or c[4] or 1
end

local function run(config)
    check_config(config)

    local window, err = pb.window.create(
        math.floor(config.width or 800), math.floor(config.height or 600), config.title or "PudimBasicsGl")
    if not window then error("pb.run: " .. tostring(err), 2) end

    local ok, init_err = pb.renderer.init()
    if not ok then
        pb.window.destroy(window)
        error("pb.run: " .. tostring(init_err), 2)
    end
    if config.resizable == false then pb.window.set_resizable(window, false) end
    if config.vsync == false then pb.window.set_vsync(window, false) end
    if config.fullscreen then pb.window.set_fullscreen(window, true) end
    if config.resize then pb.window.on_resize(window, config.resize) end
    if config.focus then pb.window.on_focus(window, config.focus) end

    local clear = config.clear_color
    if clear == nil then clear = DEFAULT_CLEAR end
    local update, draw, draw_ui = config.update, config.draw, config.draw_ui
    local fixed_dt = config.fixed_dt
    local max_dt = config.max_dt or 0.25

    local function loop()
        if config.load then config.load(window) end
        pb.time.update()  -- the first frame does not count the time spent in load
        local accumulator = 0

        while not pb.window.should_close(window) do
            pb.time.update()
            pb.window.poll_events()

            local dt = math.min(pb.time.delta(), max_dt)
            if update then
                if fixed_dt then
                    accumulator = accumulator + dt
                    while accumulator >= fixed_dt do
                        update(fixed_dt)
                        accumulator = accumulator - fixed_dt
                    end
                else
                    update(dt)
                end
            end

            local width, height = pb.window.get_framebuffer_size(window)
            if clear then pb.renderer.clear(unpack_color(clear)) end
            pb.renderer.begin(width, height)
            if draw then draw(width, height) end
            if draw_ui then
                pb.renderer.begin_ui(width, height)
                draw_ui(width, height)
                pb.renderer.end_ui()
            end
            pb.renderer.finish()
            pb.window.swap_buffers(window)
        end

        if config.quit then config.quit() end
    end

    local success, message = xpcall(loop, debug.traceback)
    pcall(pb.renderer.finish)
    pb.window.destroy(window)
    if not success then error(message, 0) end
end

return run
