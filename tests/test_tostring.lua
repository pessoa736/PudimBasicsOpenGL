-- tostring(object) shows what is inside every userdata object
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

local function like(name, value, pattern)
    local s = tostring(value)
    T.check(name .. ": " .. s, s:match(pattern) ~= nil, "expected " .. pattern)
end

-- No window needed
local watcher = pb.studio.watch({ "tests" })
like("watcher", watcher, "^Watcher%(1 path, %d+ files%)$")

local group = pb.audio.new_group()
if group then
    like("sound group", group, "^SoundGroup%(volume 1, 0 sounds%)$")
    group:destroy()
    like("destroyed sound group", group, "^SoundGroup%(destroyed%)$")
end

local sound = pb.audio.load("examples/example.mp3")
if sound then
    like("sound", sound, "^Sound%(%d+%.%d%ds, stopped, volume 1%)$")
    sound:set_looping(true)
    like("looping sound", sound, "looping")
    sound:destroy()
    like("destroyed sound", sound, "^Sound%(destroyed%)$")
end

if T.no_window then
    print("  SKIP: textures, fonts, shaders and windows need an OpenGL window")
    T.finish()
end

local win = T.window(pb, 320, 200, "tostring")
like("window", win, '^Window%(%d+x%d+ "tostring", current%)$')

local tex = pb.texture.create(4, 2)
like("texture", tex, "^Texture%(4x2%)$")
like("render target", pb.texture.create_target(8, 8), "^Texture%(8x8, target%)$")
tex:destroy()
like("destroyed texture", tex, "^Texture%(destroyed%)$")

local font = T.load_font(pb, 18)
if font then
    like("font", font, "^Font%(18px, line height [%d%.]+%)$")
    font:destroy()
    like("destroyed font", font, "^Font%(destroyed%)$")
end

local shader = pb.shader.create(
    "#version 330 core\nlayout(location = 0) in vec2 aPos;\nvoid main() { gl_Position = vec4(aPos, 0.0, 1.0); }\n",
    "#version 330 core\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n")
if shader then
    like("shader", shader, "^Shader%(program %d+%)$")
    shader:destroy()
    like("destroyed shader", shader, "^Shader%(destroyed%)$")
end

pb.window.destroy(win)
like("destroyed window", win, "^Window%(destroyed%)$")

T.finish()
