#ifndef AUDIO_H
#define AUDIO_H

typedef struct ma_engine ma_engine;
typedef struct ma_sound  ma_sound;

// A mixing group (e.g. "music", "sfx") with its own volume, pause/resume
typedef struct SoundGroup {
    ma_sound* handle;           // ma_sound_group is a ma_sound
    int       members;          // sounds currently routed through it
    struct SoundGroup* next;    // live groups (released by audio_shutdown)
} SoundGroup;

typedef struct Sound {
    ma_sound* handle;
    int       playing;
    int       looping;
    float     volume;
    float     pitch;
    int       streamed;
    SoundGroup* group;
    struct Sound* next;         // live sounds (released by audio_shutdown)
} Sound;

// Engine lifecycle. audio_shutdown releases every live sound and group
// (their handles become NULL and later calls on them do nothing).
int   audio_init(void);
void  audio_shutdown(void);

// Sound lifecycle. stream = decode from disk while playing (long music)
// instead of loading the whole file. group may be NULL.
Sound* audio_load(const char* filepath);
Sound* audio_load_ex(const char* filepath, int stream, SoundGroup* group);
void   audio_destroy(Sound* sound);

// Groups
SoundGroup* audio_group_create(void);
// Fails (returns 0) while sounds still use the group
int   audio_group_destroy(SoundGroup* group);
void  audio_group_set_volume(SoundGroup* group, float volume);
float audio_group_get_volume(SoundGroup* group);
void  audio_group_pause(SoundGroup* group);
void  audio_group_resume(SoundGroup* group);
int   audio_group_is_paused(SoundGroup* group);

// Playback control
int   audio_play(Sound* sound);
int   audio_stop(Sound* sound);
int   audio_pause(Sound* sound);
int   audio_resume(Sound* sound);

// Properties
int   audio_is_playing(Sound* sound);
int   audio_is_looping(Sound* sound);
void  audio_set_looping(Sound* sound, int loop);
float audio_get_volume(Sound* sound);
void  audio_set_volume(Sound* sound, float volume);
float audio_get_pitch(Sound* sound);
void  audio_set_pitch(Sound* sound, float pitch);
float audio_get_pan(Sound* sound);
void  audio_set_pan(Sound* sound, float pan);         // -1 left .. 0 center .. 1 right
float audio_get_duration(Sound* sound);               // seconds (0 if unknown)
float audio_get_position(Sound* sound);               // seconds
int   audio_seek(Sound* sound, float seconds);

// Master volume
float audio_get_master_volume(void);
void  audio_set_master_volume(float volume);

#endif // AUDIO_H
