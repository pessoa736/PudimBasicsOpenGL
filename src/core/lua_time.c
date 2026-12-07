#define _POSIX_C_SOURCE 200809L
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#else
#include <time.h>
#include <errno.h>
#endif

// Monotonic clock in seconds. Independent of GLFW, so the time module works
// before any window exists (now_seconds() returns 0 until GLFW is initialized).
static double now_seconds(void) {
#ifdef _WIN32
    static LARGE_INTEGER freq = {0};
    LARGE_INTEGER counter;
    if (freq.QuadPart == 0) QueryPerformanceFrequency(&freq);
    QueryPerformanceCounter(&counter);
    return (double)counter.QuadPart / (double)freq.QuadPart;
#else
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec / 1e9;
#endif
}

static void sleep_seconds(double seconds) {
    if (seconds <= 0) return;
#ifdef _WIN32
    Sleep((DWORD)(seconds * 1000.0 + 0.5));
#else
    struct timespec req;
    req.tv_sec = (time_t)seconds;
    req.tv_nsec = (long)((seconds - (double)req.tv_sec) * 1e9);
    while (nanosleep(&req, &req) == -1 && errno == EINTR) {
        // resume after signals
    }
#endif
}

static double g_time_start = 0;
static double g_delta_time = 0;
static double g_last_frame_time = 0;
static int g_time_initialized = 0;

// Auto-initialize on first use
static void ensure_time_init(void) {
    if (!g_time_initialized) {
        g_time_start = now_seconds();
        g_last_frame_time = g_time_start;
        g_time_initialized = 1;
    }
}

// pudim.time.get() -> number (total time since start)
// Accept optional self when called as pb.time:get()
static int l_time_get(lua_State* L) {
    ensure_time_init();
    lua_pushnumber(L, now_seconds() - g_time_start);
    return 1;
}

// pudim.time.delta() -> number (time since last frame)
// Accept optional self when called as pb.time:delta()
static int l_time_delta(lua_State* L) {
    lua_pushnumber(L, g_delta_time);
    return 1;
}

// pudim.time.update() - call once per frame to update delta time
// Accept optional self when called as pb.time:update()
static int l_time_update(lua_State* L) {
    (void)L;
    ensure_time_init();
    double current = now_seconds();
    g_delta_time = current - g_last_frame_time;
    g_last_frame_time = current;
    return 0;
}

// pudim.time.fps() -> number
// Accept optional self when called as pb.time:fps()
static int l_time_fps(lua_State* L) {
    if (g_delta_time > 0) {
        lua_pushnumber(L, 1.0 / g_delta_time);
    } else {
        lua_pushnumber(L, 0);
    }
    return 1;
}

// pudim.time.sleep(seconds)
// Accept optional self when called as pb.time:sleep(seconds)
static int l_time_sleep(lua_State* L) {
    int arg = 1;
    if (lua_istable(L, 1)) arg = 2; // pb.time:sleep(seconds)
    double seconds = luaL_checknumber(L, arg);
    sleep_seconds(seconds);
    return 0;
}

static const luaL_Reg time_funcs[] = {
    {"get", l_time_get},
    {"delta", l_time_delta},
    {"update", l_time_update},
    {"fps", l_time_fps},
    {"sleep", l_time_sleep},
    {NULL, NULL}
};

void lua_register_time_api(lua_State* L) {
    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }
    
    // Create time subtable
    lua_newtable(L);
    luaL_setfuncs(L, time_funcs, 0);
    lua_setfield(L, -2, "time");
    
    lua_pop(L, 1);
}
