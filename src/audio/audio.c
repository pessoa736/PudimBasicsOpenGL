#define MINIAUDIO_IMPLEMENTATION
#include "miniaudio/miniaudio.h"
#include "../util/log.h"

#include "audio.h"
#include <stdio.h>
#include <stdlib.h>

static ma_engine  g_engine;
static int        g_initialized = 0;
static Sound*      g_sounds = NULL;
static SoundGroup* g_groups = NULL;

static void release_sound_handle(Sound* sound) {
    if (sound->handle) {
        ma_sound_uninit(sound->handle);
        free(sound->handle);
        sound->handle = NULL;
    }
    if (sound->group) {
        sound->group->members--;
        sound->group = NULL;
    }
    sound->playing = 0;
}

static void release_group_handle(SoundGroup* group) {
    if (group->handle) {
        ma_sound_group_uninit(group->handle);
        free(group->handle);
        group->handle = NULL;
    }
}

int audio_init(void) {
    if (g_initialized) return 1;

    ma_engine_config cfg = ma_engine_config_init();
    ma_result result = ma_engine_init(&cfg, &g_engine);
    if (result != MA_SUCCESS) {
        PB_LOG_ERROR("Audio", "failed to initialize engine: %d", result);
        return 0;
    }

    g_initialized = 1;
    return 1;
}

void audio_shutdown(void) {
    if (!g_initialized) return;
    // Sounds and groups must be released before the engine they belong to
    for (Sound* s = g_sounds; s; s = s->next) release_sound_handle(s);
    for (SoundGroup* g = g_groups; g; g = g->next) release_group_handle(g);
    ma_engine_uninit(&g_engine);
    g_initialized = 0;
}

Sound* audio_load(const char* filepath) {
    return audio_load_ex(filepath, 0, NULL);
}

Sound* audio_load_ex(const char* filepath, int stream, SoundGroup* group) {
    if (!g_initialized) {
        if (!audio_init()) return NULL;
    }
    if (group && !group->handle) group = NULL;  // released by audio_shutdown

    Sound* sound = (Sound*)calloc(1, sizeof(Sound));
    if (!sound) return NULL;

    sound->handle = (ma_sound*)calloc(1, sizeof(ma_sound));
    if (!sound->handle) {
        free(sound);
        return NULL;
    }

    ma_uint32 flags = stream ? MA_SOUND_FLAG_STREAM : 0;
    ma_result result = ma_sound_init_from_file(
        &g_engine, filepath, flags, group ? (ma_sound_group*)group->handle : NULL, NULL, sound->handle
    );
    if (result != MA_SUCCESS) {
        PB_LOG_WARN("Audio", "failed to load '%s': %d", filepath, result);
        free(sound->handle);
        free(sound);
        return NULL;
    }

    sound->volume   = 1.0f;
    sound->pitch    = 1.0f;
    sound->looping  = 0;
    sound->playing  = 0;
    sound->streamed = stream;
    sound->group    = group;
    if (group) group->members++;

    sound->next = g_sounds;
    g_sounds = sound;
    return sound;
}

void audio_destroy(Sound* sound) {
    if (!sound) return;
    release_sound_handle(sound);
    for (Sound** it = &g_sounds; *it; it = &(*it)->next) {
        if (*it == sound) { *it = sound->next; break; }
    }
    free(sound);
}

// --- Groups ---

SoundGroup* audio_group_create(void) {
    if (!g_initialized) {
        if (!audio_init()) return NULL;
    }
    SoundGroup* group = (SoundGroup*)calloc(1, sizeof(SoundGroup));
    if (!group) return NULL;
    group->handle = (ma_sound*)calloc(1, sizeof(ma_sound_group));
    if (!group->handle) {
        free(group);
        return NULL;
    }
    ma_result r = ma_sound_group_init(&g_engine, 0, NULL, (ma_sound_group*)group->handle);
    if (r != MA_SUCCESS) {
        PB_LOG_WARN("Audio", "failed to create sound group: %d", r);
        free(group->handle);
        free(group);
        return NULL;
    }
    group->next = g_groups;
    g_groups = group;
    return group;
}

int audio_group_destroy(SoundGroup* group) {
    if (!group) return 1;
    if (group->members > 0) return 0;
    release_group_handle(group);
    for (SoundGroup** it = &g_groups; *it; it = &(*it)->next) {
        if (*it == group) { *it = group->next; break; }
    }
    free(group);
    return 1;
}

void audio_group_set_volume(SoundGroup* group, float volume) {
    if (!group || !group->handle) return;
    if (volume < 0.0f) volume = 0.0f;
    ma_sound_group_set_volume((ma_sound_group*)group->handle, volume);
}

float audio_group_get_volume(SoundGroup* group) {
    if (!group || !group->handle) return 0.0f;
    return ma_sound_group_get_volume((ma_sound_group*)group->handle);
}

void audio_group_pause(SoundGroup* group) {
    if (!group || !group->handle) return;
    ma_sound_group_stop((ma_sound_group*)group->handle);
}

void audio_group_resume(SoundGroup* group) {
    if (!group || !group->handle) return;
    ma_sound_group_start((ma_sound_group*)group->handle);
}

int audio_group_is_paused(SoundGroup* group) {
    if (!group || !group->handle) return 0;
    return !ma_sound_group_is_playing((ma_sound_group*)group->handle);
}

int audio_play(Sound* sound) {
    if (!sound || !sound->handle) return 0;
    // Rewind to start before playing
    ma_sound_seek_to_pcm_frame(sound->handle, 0);
    ma_result r = ma_sound_start(sound->handle);
    if (r == MA_SUCCESS) {
        sound->playing = 1;
        return 1;
    }
    return 0;
}

int audio_stop(Sound* sound) {
    if (!sound || !sound->handle) return 0;
    ma_sound_stop(sound->handle);
    ma_sound_seek_to_pcm_frame(sound->handle, 0);
    sound->playing = 0;
    return 1;
}

int audio_pause(Sound* sound) {
    if (!sound || !sound->handle) return 0;
    ma_sound_stop(sound->handle);
    sound->playing = 0;
    return 1;
}

int audio_resume(Sound* sound) {
    if (!sound || !sound->handle) return 0;
    ma_result r = ma_sound_start(sound->handle);
    if (r == MA_SUCCESS) {
        sound->playing = 1;
        return 1;
    }
    return 0;
}

int audio_is_playing(Sound* sound) {
    if (!sound || !sound->handle) return 0;
    return ma_sound_is_playing(sound->handle);
}

int audio_is_looping(Sound* sound) {
    if (!sound || !sound->handle) return 0;
    return ma_sound_is_looping(sound->handle);
}

void audio_set_looping(Sound* sound, int loop) {
    if (!sound || !sound->handle) return;
    ma_sound_set_looping(sound->handle, loop);
    sound->looping = loop;
}

float audio_get_volume(Sound* sound) {
    if (!sound || !sound->handle) return 0.0f;
    return ma_sound_get_volume(sound->handle);
}

void audio_set_volume(Sound* sound, float volume) {
    if (!sound || !sound->handle) return;
    if (volume < 0.0f) volume = 0.0f;
    ma_sound_set_volume(sound->handle, volume);
    sound->volume = volume;
}

float audio_get_pitch(Sound* sound) {
    if (!sound || !sound->handle) return 1.0f;
    return ma_sound_get_pitch(sound->handle);
}

void audio_set_pitch(Sound* sound, float pitch) {
    if (!sound || !sound->handle) return;
    if (pitch < 0.1f) pitch = 0.1f;
    ma_sound_set_pitch(sound->handle, pitch);
    sound->pitch = pitch;
}

float audio_get_pan(Sound* sound) {
    if (!sound || !sound->handle) return 0.0f;
    return ma_sound_get_pan(sound->handle);
}

void audio_set_pan(Sound* sound, float pan) {
    if (!sound || !sound->handle) return;
    if (pan < -1.0f) pan = -1.0f;
    if (pan > 1.0f) pan = 1.0f;
    ma_sound_set_pan(sound->handle, pan);
}

float audio_get_duration(Sound* sound) {
    if (!sound || !sound->handle) return 0.0f;
    float length = 0.0f;
    if (ma_sound_get_length_in_seconds(sound->handle, &length) != MA_SUCCESS) return 0.0f;
    return length;
}

float audio_get_position(Sound* sound) {
    if (!sound || !sound->handle) return 0.0f;
    float cursor = 0.0f;
    if (ma_sound_get_cursor_in_seconds(sound->handle, &cursor) != MA_SUCCESS) return 0.0f;
    return cursor;
}

int audio_seek(Sound* sound, float seconds) {
    if (!sound || !sound->handle) return 0;
    if (seconds < 0.0f) seconds = 0.0f;
    return ma_sound_seek_to_second(sound->handle, seconds) == MA_SUCCESS;
}

float audio_get_master_volume(void) {
    if (!g_initialized) return 0.0f;
    return ma_engine_get_volume(&g_engine);
}

void audio_set_master_volume(float volume) {
    if (!g_initialized) {
        if (!audio_init()) return;
    }
    if (volume < 0.0f) volume = 0.0f;
    ma_engine_set_volume(&g_engine, volume);
}
