-- Audio: streaming, pan, seek/duration, groups, shutdown with live sounds.
-- Generates a 1 s WAV file; needs no window. Skips if no audio engine.
local T = dofile("tests/helper.lua")
local pb = T.require_pb()
local A = pb.audio

-- 1 second, 8 kHz, mono, 16-bit sine
local function write_wav(path)
    local rate, n = 8000, 8000
    local samples = {}
    for i = 0, n - 1 do
        samples[#samples + 1] = string.pack("<i2", math.floor(math.sin(i / rate * 440 * 2 * math.pi) * 8000))
    end
    local data = table.concat(samples)
    local f = assert(io.open(path, "wb"))
    f:write("RIFF", string.pack("<I4", 36 + #data), "WAVE",
        "fmt ", string.pack("<I4I2I2I4I4I2I2", 16, 1, 1, rate, rate * 2, 2, 16),
        "data", string.pack("<I4", #data), data)
    f:close()
end

local wav = os.tmpname() .. ".wav"
write_wav(wav)

local group, gerr = A.new_group()
if not group then
    print("  SKIP: no audio engine (" .. tostring(gerr) .. ")")
    os.remove(wav)
    os.exit(T.SKIP_CODE)
end

-- ── Loading ────────────────────────────────────────────────────────────────
local snd = A.load(wav)
T.check("load without options", snd ~= nil and not snd:is_streamed())
local music = A.load(wav, { stream = true, group = group })
T.check("load streamed into a group", music ~= nil and music:is_streamed())
T.check("bad options.group raises", not pcall(A.load, wav, { group = 42 }))
local missing, err = A.load("does/not/exist.wav", { stream = true })
T.check("missing file: nil + message with path", missing == nil and err:find("exist.wav", 1, true), err)

-- ── Duration / seek / position ─────────────────────────────────────────────
T.check("duration ~ 1 s", math.abs(snd:get_duration() - 1.0) < 0.05, snd:get_duration())
T.check("streamed duration ~ 1 s", math.abs(music:get_duration() - 1.0) < 0.05, music:get_duration())
T.check("seek returns true", snd:seek(0.5) == true)
T.check("position after seek ~ 0.5", math.abs(snd:get_position() - 0.5) < 0.05, snd:get_position())

-- ── Pan ────────────────────────────────────────────────────────────────────
T.check("default pan is 0", snd:get_pan() == 0)
snd:set_pan(-0.5)
T.check("set_pan", math.abs(snd:get_pan() + 0.5) < 1e-6)
snd:set_pan(5)
T.check("pan clamped to 1", snd:get_pan() == 1)

-- ── Groups ─────────────────────────────────────────────────────────────────
T.check("group volume default 1", math.abs(group:get_volume() - 1) < 1e-6)
group:set_volume(0.25)
T.check("group set_volume", math.abs(group:get_volume() - 0.25) < 1e-6)
T.check("group not paused", not group:is_paused())
group:pause()
T.check("group paused", group:is_paused())
group:resume()
T.check("group resumed", not group:is_paused())

local ok, derr = group:destroy()
T.check("destroying a group in use fails", ok == nil and type(derr) == "string")
music:destroy()
T.check("group destroy after its sounds are gone", group:destroy() == true)
T.check("destroyed group is inert", pcall(group.set_volume, group, 1) and group:get_volume() == 0)
T.check("loading into a destroyed group raises", not pcall(A.load, wav, { group = group }))

-- Sounds keep their group alive for the garbage collector
do
    local g2 = A.new_group()
    local s2 = A.load(wav, { group = g2 })
    g2 = nil
    collectgarbage(); collectgarbage()
    T.check("group kept alive by its sound", pcall(s2.play, s2))
    s2:stop()
end

-- ── Shutdown with live sounds and groups ───────────────────────────────────
local g3 = A.new_group()
local s3 = A.load(wav, { group = g3 })
s3:play()
T.check("shutdown with live sounds does not crash", pcall(A.shutdown))
T.check("sounds are inert after shutdown", pcall(function()
    s3:play(); s3:set_pan(0.3); s3:seek(0.1); g3:set_volume(0.5)
end) and not s3:is_playing())
collectgarbage(); collectgarbage()
T.check("collecting released sounds is safe", true)

-- The engine comes back on the next load
local s4 = A.load(wav)
T.check("load after shutdown works", s4 ~= nil and s4:get_duration() > 0.9)

os.remove(wav)
T.finish()
