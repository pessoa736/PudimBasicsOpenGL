#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <stdlib.h>
#include "../audio/audio.h"
#include <stdio.h>

#define SOUND_METATABLE "PudimBasicsGl.Sound"
#define GROUP_METATABLE "PudimBasicsGl.SoundGroup"

static int audio_engine_initialized = 0;

static void ensure_audio_init(void) {
    if (!audio_engine_initialized) {
        audio_init();
        audio_engine_initialized = 1;
    }
}

static Sound** check_sound(lua_State* L, int index) {
    return (Sound**)luaL_checkudata(L, index, SOUND_METATABLE);
}

static SoundGroup** check_group(lua_State* L, int index) {
    return (SoundGroup**)luaL_checkudata(L, index, GROUP_METATABLE);
}

// pb.audio.load(filepath, options?) -> Sound | nil, err
// options = { stream = true (decode from disk while playing: long music),
//             group = <SoundGroup> }
static int l_audio_load(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1) && lua_type(L, 2) == LUA_TSTRING) arg = 2;  // pb.audio:load(path)
    const char* filepath = luaL_checkstring(L, arg);

    int stream = 0;
    SoundGroup* group = NULL;
    int group_idx = 0;
    if (!lua_isnoneornil(L, arg + 1)) {
        luaL_checktype(L, arg + 1, LUA_TTABLE);
        lua_getfield(L, arg + 1, "stream");
        stream = lua_toboolean(L, -1);
        lua_pop(L, 1);
        lua_getfield(L, arg + 1, "group");
        if (!lua_isnil(L, -1)) {
            SoundGroup** g = (SoundGroup**)luaL_testudata(L, -1, GROUP_METATABLE);
            if (!g) return luaL_error(L, "options.group must be a group from audio.new_group()");
            if (!*g || !(*g)->handle) return luaL_error(L, "options.group was destroyed");
            group = *g;
            group_idx = lua_gettop(L);
        } else {
            lua_pop(L, 1);
        }
    }

    ensure_audio_init();

    Sound* snd = audio_load_ex(filepath, stream, group);
    if (!snd) {
        lua_pushnil(L);
        lua_pushfstring(L, "Failed to load audio file: %s", filepath);
        return 2;
    }

    // User value 1 keeps the group alive while this sound uses it
    Sound** udata = (Sound**)lua_newuserdatauv(L, sizeof(Sound*), 1);
    *udata = snd;
    if (group_idx) {
        lua_pushvalue(L, group_idx);
        lua_setiuservalue(L, -2, 1);
    }

    luaL_getmetatable(L, SOUND_METATABLE);
    lua_setmetatable(L, -2);

    return 1;
}

// pb.audio.new_group() -> SoundGroup | nil, err
static int l_audio_new_group(lua_State* L) {
    ensure_audio_init();
    SoundGroup* group = audio_group_create();
    if (!group) {
        lua_pushnil(L);
        lua_pushstring(L, "Failed to create sound group (no audio device?)");
        return 2;
    }
    SoundGroup** udata = (SoundGroup**)lua_newuserdatauv(L, sizeof(SoundGroup*), 0);
    *udata = group;
    luaL_getmetatable(L, GROUP_METATABLE);
    lua_setmetatable(L, -2);
    return 1;
}

// group:set_volume(v) / group:get_volume()
static int l_group_set_volume(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    float v = (float)luaL_checknumber(L, 2);
    if (*g) audio_group_set_volume(*g, v);
    return 0;
}

static int l_group_get_volume(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    lua_pushnumber(L, *g ? audio_group_get_volume(*g) : 0.0);
    return 1;
}

// group:pause() / group:resume() / group:is_paused()
static int l_group_pause(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    if (*g) audio_group_pause(*g);
    return 0;
}

static int l_group_resume(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    if (*g) audio_group_resume(*g);
    return 0;
}

static int l_group_is_paused(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    lua_pushboolean(L, *g ? audio_group_is_paused(*g) : 0);
    return 1;
}

// group:destroy() -> true | nil, err (fails while sounds still use it)
static int l_group_destroy(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    if (*g) {
        if (!audio_group_destroy(*g)) {
            lua_pushnil(L);
            lua_pushstring(L, "group still has sounds: destroy them first");
            return 2;
        }
        *g = NULL;
    }
    lua_pushboolean(L, 1);
    return 1;
}

static int l_group_gc(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    // Sounds keep their group alive, so normally none is left here
    if (*g && audio_group_destroy(*g)) *g = NULL;
    return 0;
}

static const luaL_Reg group_methods[] = {
    {"set_volume", l_group_set_volume},
    {"get_volume", l_group_get_volume},
    {"pause",      l_group_pause},
    {"resume",     l_group_resume},
    {"is_paused",  l_group_is_paused},
    {"destroy",    l_group_destroy},
    {NULL, NULL}
};

// sound:play()
static int l_sound_play(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    if (*snd) audio_play(*snd);
    return 0;
}

// sound:stop()
static int l_sound_stop(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    if (*snd) audio_stop(*snd);
    return 0;
}

// sound:pause()
static int l_sound_pause(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    if (*snd) audio_pause(*snd);
    return 0;
}

// sound:resume()
static int l_sound_resume(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    if (*snd) audio_resume(*snd);
    return 0;
}

// sound:is_playing() -> boolean
static int l_sound_is_playing(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushboolean(L, *snd ? audio_is_playing(*snd) : 0);
    return 1;
}

// sound:set_looping(loop)
static int l_sound_set_looping(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    int loop = lua_toboolean(L, 2);
    if (*snd) audio_set_looping(*snd, loop);
    return 0;
}

// sound:is_looping() -> boolean
static int l_sound_is_looping(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushboolean(L, *snd ? audio_is_looping(*snd) : 0);
    return 1;
}

// sound:set_volume(volume)
static int l_sound_set_volume(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    float vol = (float)luaL_checknumber(L, 2);
    if (*snd) audio_set_volume(*snd, vol);
    return 0;
}

// sound:get_volume() -> number
static int l_sound_get_volume(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushnumber(L, *snd ? audio_get_volume(*snd) : 0.0);
    return 1;
}

// sound:set_pitch(pitch)
static int l_sound_set_pitch(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    float pitch = (float)luaL_checknumber(L, 2);
    if (*snd) audio_set_pitch(*snd, pitch);
    return 0;
}

// sound:get_pitch() -> number
static int l_sound_get_pitch(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushnumber(L, *snd ? audio_get_pitch(*snd) : 1.0);
    return 1;
}

// sound:set_pan(pan)  -- -1 left .. 0 center .. 1 right
static int l_sound_set_pan(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    float pan = (float)luaL_checknumber(L, 2);
    if (*snd) audio_set_pan(*snd, pan);
    return 0;
}

// sound:get_pan() -> number
static int l_sound_get_pan(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushnumber(L, *snd ? audio_get_pan(*snd) : 0.0);
    return 1;
}

// sound:get_duration() -> seconds
static int l_sound_get_duration(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushnumber(L, *snd ? audio_get_duration(*snd) : 0.0);
    return 1;
}

// sound:get_position() -> seconds
static int l_sound_get_position(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushnumber(L, *snd ? audio_get_position(*snd) : 0.0);
    return 1;
}

// sound:seek(seconds) -> boolean
static int l_sound_seek(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    float t = (float)luaL_checknumber(L, 2);
    lua_pushboolean(L, *snd ? audio_seek(*snd, t) : 0);
    return 1;
}

// sound:is_streamed() -> boolean
static int l_sound_is_streamed(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    lua_pushboolean(L, *snd && (*snd)->streamed);
    return 1;
}

// sound:destroy()
static int l_sound_destroy(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    if (*snd) {
        audio_destroy(*snd);
        *snd = NULL;
    }
    return 0;
}

// pb.audio.set_master_volume(volume)
static int l_audio_set_master_volume(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2;
    float vol = (float)luaL_checknumber(L, arg);
    ensure_audio_init();
    audio_set_master_volume(vol);
    return 0;
}

// pb.audio.get_master_volume() -> number
static int l_audio_get_master_volume(lua_State* L) {
    ensure_audio_init();
    lua_pushnumber(L, audio_get_master_volume());
    return 1;
}

// pb.audio.shutdown()
static int l_audio_shutdown(lua_State* L) {
    (void)L;
    audio_shutdown();
    audio_engine_initialized = 0;
    return 0;
}

// Module-level functions
static const luaL_Reg audio_module_funcs[] = {
    {"load",              l_audio_load},
    {"new_group",         l_audio_new_group},
    {"set_master_volume", l_audio_set_master_volume},
    {"get_master_volume", l_audio_get_master_volume},
    {"shutdown",          l_audio_shutdown},
    {NULL, NULL}
};

// Sound object methods
// tostring(sound) -> "Sound(3.20s, playing, looping)"
static int l_sound_tostring(lua_State* L) {
    Sound** snd = check_sound(L, 1);
    if (!*snd || !(*snd)->handle) {
        lua_pushliteral(L, "Sound(destroyed)");
        return 1;
    }
    char buf[96];
    snprintf(buf, sizeof(buf), "Sound(%.2fs, %s%s%s, volume %g)", (double)audio_get_duration(*snd),
             audio_is_playing(*snd) ? "playing" : "stopped",
             (*snd)->looping ? ", looping" : "", (*snd)->streamed ? ", streamed" : "",
             (double)(*snd)->volume);
    lua_pushstring(L, buf);
    return 1;
}

// tostring(group) -> "SoundGroup(volume 0.5, 2 sounds)"
static int l_group_tostring(lua_State* L) {
    SoundGroup** g = check_group(L, 1);
    if (!*g || !(*g)->handle) {
        lua_pushliteral(L, "SoundGroup(destroyed)");
        return 1;
    }
    char buf[96];
    snprintf(buf, sizeof(buf), "SoundGroup(volume %g, %d sound%s%s)", (double)audio_group_get_volume(*g),
             (*g)->members, (*g)->members == 1 ? "" : "s", audio_group_is_paused(*g) ? ", paused" : "");
    lua_pushstring(L, buf);
    return 1;
}

static const luaL_Reg sound_methods[] = {
    {"play",         l_sound_play},
    {"stop",         l_sound_stop},
    {"pause",        l_sound_pause},
    {"resume",       l_sound_resume},
    {"is_playing",   l_sound_is_playing},
    {"set_looping",  l_sound_set_looping},
    {"is_looping",   l_sound_is_looping},
    {"set_volume",   l_sound_set_volume},
    {"get_volume",   l_sound_get_volume},
    {"set_pitch",    l_sound_set_pitch},
    {"get_pitch",    l_sound_get_pitch},
    {"set_pan",      l_sound_set_pan},
    {"get_pan",      l_sound_get_pan},
    {"get_duration", l_sound_get_duration},
    {"get_position", l_sound_get_position},
    {"seek",         l_sound_seek},
    {"is_streamed",  l_sound_is_streamed},
    {"destroy",      l_sound_destroy},
    {NULL, NULL}
};

void lua_register_audio_api(lua_State* L) {
    // Create Sound metatable
    luaL_newmetatable(L, SOUND_METATABLE);

    lua_pushvalue(L, -1);
    lua_setfield(L, -2, "__index");

    luaL_setfuncs(L, sound_methods, 0);

    // __gc calls destroy
    lua_pushcfunction(L, l_sound_destroy);
    lua_setfield(L, -2, "__gc");
    lua_pushcfunction(L, l_sound_tostring);
    lua_setfield(L, -2, "__tostring");

    lua_pop(L, 1); // pop metatable

    luaL_newmetatable(L, GROUP_METATABLE);
    lua_pushvalue(L, -1);
    lua_setfield(L, -2, "__index");
    luaL_setfuncs(L, group_methods, 0);
    lua_pushcfunction(L, l_group_gc);
    lua_setfield(L, -2, "__gc");
    lua_pushcfunction(L, l_group_tostring);
    lua_setfield(L, -2, "__tostring");
    lua_pop(L, 1);

    // Register into PudimBasicsGl table
    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }

    lua_newtable(L);
    luaL_setfuncs(L, audio_module_funcs, 0);
    lua_setfield(L, -2, "audio");

    lua_pop(L, 1);
}
