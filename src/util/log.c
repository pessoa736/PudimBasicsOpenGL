#include "log.h"
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static PbLogLevel g_level = PB_LOG_WARN;

static const char* const LEVEL_NAMES[] = { "none", "error", "warn", "info", "debug" };

void pb_log_set_level(PbLogLevel level) {
    if (level < PB_LOG_NONE) level = PB_LOG_NONE;
    if (level > PB_LOG_DEBUG) level = PB_LOG_DEBUG;
    g_level = level;
}

PbLogLevel pb_log_get_level(void) {
    return g_level;
}

int pb_log_level_from_name(const char* name) {
    if (!name) return -1;
    for (int i = 0; i <= PB_LOG_DEBUG; i++) {
        if (strcmp(name, LEVEL_NAMES[i]) == 0) return i;
    }
    if (strcmp(name, "warning") == 0) return PB_LOG_WARN;
    return -1;
}

const char* pb_log_level_name(PbLogLevel level) {
    if (level < PB_LOG_NONE || level > PB_LOG_DEBUG) return "unknown";
    return LEVEL_NAMES[level];
}

void pb_log_init_from_env(void) {
    int level = pb_log_level_from_name(getenv("PB_LOG_LEVEL"));
    if (level >= 0) g_level = (PbLogLevel)level;
}

void pb_log(PbLogLevel level, const char* tag, const char* fmt, ...) {
    if (level == PB_LOG_NONE || level > g_level) return;

    static const char* const prefixes[] = { "", "error", "warning", "info", "debug" };
    fprintf(stderr, "[PudimBasicsGl %s] %s: ", tag ? tag : "", prefixes[level]);

    va_list args;
    va_start(args, fmt);
    vfprintf(stderr, fmt, args);
    va_end(args);

    fputc('\n', stderr);
}
