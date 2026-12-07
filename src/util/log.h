#ifndef PB_LOG_H
#define PB_LOG_H

// Leveled logging. Everything goes to stderr; nothing is written to stdout.
//
// Default level: PB_LOG_WARN (warnings and errors). Change it from Lua with
// PudimBasicsGl.set_log_level("info") or with the PB_LOG_LEVEL environment
// variable (none, error, warn, info, debug).

typedef enum {
    PB_LOG_NONE = 0,
    PB_LOG_ERROR,
    PB_LOG_WARN,
    PB_LOG_INFO,
    PB_LOG_DEBUG
} PbLogLevel;

void pb_log_set_level(PbLogLevel level);
PbLogLevel pb_log_get_level(void);

// Parse "none" / "error" / "warn" / "info" / "debug". Returns -1 if unknown.
int pb_log_level_from_name(const char* name);
const char* pb_log_level_name(PbLogLevel level);

// Reads PB_LOG_LEVEL once (called when the module is loaded)
void pb_log_init_from_env(void);

#if defined(__GNUC__) || defined(__clang__)
__attribute__((format(printf, 3, 4)))
#endif
void pb_log(PbLogLevel level, const char* tag, const char* fmt, ...);

#define PB_LOG_ERROR(tag, ...) pb_log(PB_LOG_ERROR, tag, __VA_ARGS__)
#define PB_LOG_WARN(tag, ...)  pb_log(PB_LOG_WARN, tag, __VA_ARGS__)
#define PB_LOG_INFO(tag, ...)  pb_log(PB_LOG_INFO, tag, __VA_ARGS__)
#define PB_LOG_DEBUG(tag, ...) pb_log(PB_LOG_DEBUG, tag, __VA_ARGS__)

#endif // PB_LOG_H
