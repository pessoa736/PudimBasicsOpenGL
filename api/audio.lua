-- pb.audio: sounds, music and mixing groups. See api/README.md.
return {
    name = "audio",
    summary = "Audio loading and playback module",
    classes = {
        {
            name = "Sound",
            metatable = "PudimBasicsGl.Sound",
            instance = "sound",
            doc = [[
A loaded sound or music (userdata), made with `pb.audio.load()`.

Freed by the **garbage collector** or by `destroy()`. `tostring(sound)`
shows its length and whether it is playing.]],
            example = [[
local sfx = pb.audio.load("jump.wav")
sfx:play()
sfx:set_volume(0.5)]],
            methods = {
                {
                    name = "play",
                    summary = "Play from the beginning",
                    summary_pt = "Toca do início",
                    doc = "Play the sound from the beginning",
                },
                {
                    name = "stop",
                    summary = "Stop and rewind",
                    summary_pt = "Para e rebobina",
                    doc = "Stop playback and rewind to start",
                },
                {
                    name = "pause",
                    summary = "Pause at current position",
                    summary_pt = "Pausa na posição atual",
                    doc = "Pause playback at the current position",
                },
                {
                    name = "resume",
                    summary = "Resume from paused position",
                    summary_pt = "Retoma de onde pausou",
                    doc = "Resume playback from where it was paused",
                },
                {
                    name = "is_playing",
                    summary = "Check if playing",
                    summary_pt = "Verifica se está tocando",
                    doc = "Check if the sound is currently playing",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "set_looping",
                    summary = "Enable/disable looping",
                    summary_pt = "Habilita/desabilita loop",
                    doc = "Enable or disable looping",
                    params = {
                        { "loop", "boolean" },
                    },
                },
                {
                    name = "is_looping",
                    summary = "Check if looping",
                    summary_pt = "Verifica se está em loop",
                    doc = "Check if looping is enabled",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "set_volume",
                    summary = "Set volume (0.0 = silent, 1.0 = normal)",
                    summary_pt = "Define volume (0.0 = mudo, 1.0 = normal)",
                    doc = "Set volume (`0.0` = silent, `1.0` = normal, `>1.0` = amplified)",
                    params = {
                        { "volume", "number" },
                    },
                },
                {
                    name = "get_volume",
                    summary = "Get current volume",
                    summary_pt = "Retorna volume atual",
                    doc = "Get current volume",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "set_pitch",
                    summary = "Set pitch (1.0 = normal, 0.5 = slow, 2.0 = fast)",
                    summary_pt = "Define pitch (1.0 = normal, 0.5 = lento, 2.0 = rápido)",
                    doc = "Set pitch/speed (`1.0` = normal, `0.5` = half, `2.0` = double)",
                    params = {
                        { "pitch", "number" },
                    },
                },
                {
                    name = "get_pitch",
                    summary = "Get current pitch",
                    summary_pt = "Retorna pitch atual",
                    doc = "Get current pitch",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "set_pan",
                    summary = "Stereo position (-1 left, 0 center, 1 right)",
                    summary_pt = "Posição estéreo (-1 esquerda, 0 centro, 1 direita)",
                    doc = "Stereo position: `-1` left, `0` center, `1` right",
                    params = {
                        { "pan", "number" },
                    },
                },
                {
                    name = "get_pan",
                    summary = "Current stereo position",
                    summary_pt = "Posição estéreo atual",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "get_duration",
                    summary = "Length in seconds",
                    summary_pt = "Duração em segundos",
                    doc = "Length in seconds (`0` if unknown)",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "get_position",
                    summary = "Playback position in seconds",
                    summary_pt = "Posição de reprodução em segundos",
                    doc = "Playback position in seconds",
                    returns = {
                        { "number" },
                    },
                },
                {
                    name = "seek",
                    summary = "Jump to a position",
                    summary_pt = "Pula para uma posição",
                    doc = "Jump to a position",
                    params = {
                        { "seconds", "number" },
                    },
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "is_streamed",
                    summary = "Loaded with `stream = true`",
                    summary_pt = "Carregado com `stream = true`",
                    doc = "`true` if loaded with `{ stream = true }`",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "destroy",
                    summary = "Free sound resources",
                    summary_pt = "Libera recursos do som",
                    doc = "Destroy the sound and free resources",
                },
            },
        },
        {
            name = "SoundGroup",
            metatable = "PudimBasicsGl.SoundGroup",
            instance = "group",
            doc = [[
A mixing group (e.g. music, sfx) made with `pb.audio.new_group()`: its volume
and pause apply to every sound loaded with `{ group = group }`.
`tostring(group)` shows its volume and how many sounds use it.]],
            methods = {
                {
                    name = "set_volume",
                    summary = "Volume of every sound in the group",
                    summary_pt = "Volume de todos os sons do grupo",
                    doc = "Set the volume of every sound in the group (multiplies each sound's own volume).",
                    params = {
                        { "volume", "number", "`0` silent, `1` normal" },
                    },
                },
                {
                    name = "get_volume",
                    summary = "Current group volume",
                    summary_pt = "Volume atual do grupo",
                    doc = "The group volume.",
                    returns = {
                        { "number", "volume" },
                    },
                },
                {
                    name = "pause",
                    summary = "Pause every sound in the group",
                    summary_pt = "Pausa todos os sons do grupo",
                    doc = "Pause every sound in the group (e.g. the game sounds while a menu is open).",
                },
                {
                    name = "resume",
                    summary = "Resume the paused group",
                    summary_pt = "Retoma o grupo pausado",
                    doc = "Resume the sounds paused by `pause()`.",
                },
                {
                    name = "is_paused",
                    summary = "Check if the group is paused",
                    summary_pt = "Verifica se o grupo está pausado",
                    doc = "`true` between `pause()` and `resume()`.",
                    returns = {
                        { "boolean" },
                    },
                },
                {
                    name = "destroy",
                    summary = "Free the group (fails while sounds still use it)",
                    summary_pt = "Libera o grupo (falha enquanto sons ainda o usam)",
                    doc = "Free the group. Fails while sounds still use it: destroy those first.",
                    returns = {
                        { "true|nil", "ok" },
                        { "string?", "error" },
                    },
                },
            },
        },
        {
            name = "AudioLoadOptions",
            exact = true,
            fields = {
                { "stream?", "boolean", "Decode from disk while playing (long music) instead of loading it all" },
                { "group?", "SoundGroup", "Route the sound through this group" },
            },
        },
    },
    functions = {
        {
            name = "load",
            summary = "Load audio file (WAV, MP3, FLAC), returns Sound. `options = { stream = true, group = g }`",
            summary_pt = "Carrega arquivo de áudio (WAV, MP3, FLAC), retorna Sound. `opcoes = { stream = true, group = g }`",
            doc = [[
Load an audio file (**WAV**, **MP3**, **FLAC**).

Returns `nil, error_string` on failure (does **not** throw).]],
            params = {
                { "filepath", "string", "Path to the audio file" },
                { "options?", "AudioLoadOptions", "`{ stream = true, group = music_group }`" },
            },
            returns = {
                { "Sound?", "sound", "The loaded sound, or `nil` on failure" },
                { "string?", "error", "Error message if loading failed" },
            },
            overloads = {
                "fun(self: PudimBasicsGl.audio, filepath: string, options?: AudioLoadOptions): Sound?, string?",
            },
            example = [[
local music, err = pb.audio.load("background.mp3")
if music then
    music:set_looping(true)
    music:play()
end]],
        },
        {
            name = "new_group",
            summary = "Create a volume group (e.g. music / sfx) with `set_volume`, `get_volume`, `pause`, `resume`, `is_paused`, `destroy`",
            summary_pt = "Cria um grupo de volume (ex.: música / efeitos) com `set_volume`, `get_volume`, `pause`, `resume`, `is_paused`, `destroy`",
            doc = "Create a mixing group with its own volume and pause/resume.",
            returns = {
                { "SoundGroup?", "group" },
                { "string?", "error" },
            },
            example = [[
local music = pb.audio.new_group()
local song = pb.audio.load("theme.mp3", { stream = true, group = music })
music:set_volume(0.4)]],
        },
        {
            name = "set_master_volume",
            summary = "Set master volume (0.0–2.0)",
            summary_pt = "Define volume master (0.0–2.0)",
            doc = "Set the **master volume** (affects all sounds globally).",
            params = {
                { "volume", "number", "Master volume (`0.0` = silent, `1.0` = normal, `>1.0` = amplified)" },
            },
            example = "pb.audio.set_master_volume(0.3)  -- 30% volume",
        },
        {
            name = "get_master_volume",
            summary = "Get current master volume",
            summary_pt = "Retorna volume master atual",
            doc = "Get the current **master volume**.",
            returns = {
                { "number", "volume", "Current master volume" },
            },
        },
        {
            name = "shutdown",
            summary = "Shutdown audio engine",
            summary_pt = "Encerra o engine de áudio",
            doc = [[
Shut down the audio engine and release **all** audio resources.

Live sounds and groups become inert; the engine starts again on the next
`load`.]],
        },
    },
}
