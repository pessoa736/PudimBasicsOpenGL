-- pb.time: frame time and FPS. See api/README.md.
return {
    name = "time",
    summary = "Time/delta time module",
    doc = [[
Frame time, FPS and sleeping. Every function also accepts method-style
calls (`pb.time:get()`).]],
    functions = {
        {
            name = "get",
            summary = "Get total time since init",
            summary_pt = "Tempo total desde a inicialização",
            doc = "Get **total elapsed time** since the library was initialized.",
            returns = {
                { "number", "time", "Time in seconds" },
            },
        },
        {
            name = "delta",
            summary = "Get time since last frame",
            summary_pt = "Tempo desde o último frame",
            doc = "Get the **delta time** (time elapsed since the last frame).",
            returns = {
                { "number", "dt", "Delta time in seconds" },
            },
            example = [[
local dt = pb.time.delta()
player.x = player.x + speed * dt  -- frame-rate independent movement]],
        },
        {
            name = "update",
            summary = "Update time system (call once per frame)",
            summary_pt = "Atualiza o sistema de tempo (chamar por frame)",
            doc = [[
Update the time system. Call **once per frame** at the start of the loop.

Must be called **before** `delta()` or `fps()` to get accurate values.]],
            example = [[
while not pb.window.should_close(window) do
    pb.time.update()
    local dt = pb.time.delta()
    -- ...
end]],
        },
        {
            name = "fps",
            summary = "Get current FPS",
            summary_pt = "FPS atual",
            doc = [[
Get the current **frames per second**.

Updates each frame based on `delta()`.]],
            returns = {
                { "number", "fps", "Current FPS" },
            },
        },
        {
            name = "sleep",
            summary = "Pause the program (real sleep, no busy-wait)",
            summary_pt = "Pausa o programa (sleep de verdade, sem busy-wait)",
            doc = [[
Pause the whole program for `seconds`, without using the CPU.

Works before any window exists (it uses the system's monotonic clock). For
frame pacing prefer **VSync**: sleeping inside the loop delays input too.]],
            params = {
                { "seconds", "number", "Duration to sleep in seconds" },
            },
        },
    },
}
