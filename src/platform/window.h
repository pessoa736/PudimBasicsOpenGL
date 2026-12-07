#ifndef WINDOW_H
#define WINDOW_H

#define GLFW_INCLUDE_NONE
#include <GLFW/glfw3.h>
#include "input.h"

// Callback for window resize events
typedef void (*WindowResizeCallback)(int width, int height, void* user_data);

typedef struct Window {
    GLFWwindow* handle;
    int width;
    int height;
    const char* title;
    int is_fullscreen;
    int windowed_x, windowed_y;    // Position before fullscreen
    int windowed_w, windowed_h;    // Size before fullscreen
    WindowResizeCallback resize_callback;
    void* resize_user_data;
    unsigned int context_id;       // OpenGL context id (see render/gl_context.h)
    unsigned int group_id;         // share group id
    struct Window* next;           // intrusive list of live windows
    InputState input;              // keyboard/mouse/scroll/text for this window
    int pending_resize;            // events delivered by the last poll, waiting
    int pending_focus;             // to be dispatched to Lua callbacks
    int focused;
} Window;

Window* window_create(int width, int height, const char* title);
void window_destroy(Window* window);
int window_should_close(Window* window);
// Start a new input frame for every window, update gamepads and process
// pending OS events (the window argument is ignored: events are global)
void window_poll_events(Window* window);
void window_swap_buffers(Window* window);

// Make this window's OpenGL context current. Drawing and input queries
// always target the current window.
void window_make_current(Window* window);

// The window whose context is current (NULL if no window exists)
Window* window_get_current(void);

// First live window (iterate with ->next)
Window* window_list(void);

// Feed synthetic input to a window, exactly as if GLFW had delivered it
// (used by input.inject_* for tests and replays)
void window_inject_key(Window* window, int key, int action);
void window_inject_mouse_button(Window* window, int button, int action);
void window_inject_mouse_position(Window* window, double x, double y);
void window_inject_scroll(Window* window, double dx, double dy);
void window_inject_char(Window* window, unsigned int codepoint);
void window_inject_text(Window* window, const char* utf8, size_t len);

// Cursor position in window coordinates (last callback/injection, else GLFW)
void window_get_mouse_position(Window* window, double* x, double* y);

// Number of live windows
int window_count(void);

// Terminate GLFW if no window is left (called when the Lua state closes)
void window_shutdown_platform(void);

// New functions
void window_set_vsync(Window* window, int enabled);
int window_get_vsync(Window* window);
void window_set_fullscreen(Window* window, int fullscreen);
int window_is_fullscreen(Window* window);
void window_toggle_fullscreen(Window* window);
void window_set_size(Window* window, int width, int height);
void window_get_size(Window* window, int* width, int* height);
void window_set_position(Window* window, int x, int y);
void window_get_position(Window* window, int* x, int* y);
void window_set_title(Window* window, const char* title);
void window_set_resize_callback(Window* window, WindowResizeCallback callback, void* user_data);
void window_focus(Window* window);
int window_is_focused(Window* window);
void window_set_resizable(Window* window, int resizable);

#endif // WINDOW_H
