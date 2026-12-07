#define _POSIX_C_SOURCE 200809L
#include "window.h"
#include "../util/log.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <glad/glad.h>
#include "../render/gl_context.h"

#ifdef __linux__
#include <dlfcn.h>
#endif

static int vsync_enabled = 1;

#ifdef __linux__
// Try to dlopen the GLFW shared library with RTLD_GLOBAL so symbols are available
// without requiring the user to set LD_PRELOAD. Keep the handle for the process
// lifetime so the library is not unloaded.
static void* glfw_preload_handle = NULL;
static void try_preload_glfw(void) {
    if (glfw_preload_handle) return;
    const char* names[] = {"libglfw.so.3", "libglfw.so", NULL};
    for (int i = 0; names[i]; ++i) {
        void* h = dlopen(names[i], RTLD_NOW | RTLD_GLOBAL);
        if (h) {
            glfw_preload_handle = h;
            break;
        }
    }
}
#endif

// Live windows (most recently created first) and GLFW init refcount
static Window* g_windows = NULL;
static Window* g_current = NULL;
static int g_window_count = 0;

static void set_current(Window* window) {
    g_current = window;
    if (window && window->handle) {
        glfwMakeContextCurrent(window->handle);
        gl_ctx_set_current(window->context_id, window->group_id);
    } else {
        glfwMakeContextCurrent(NULL);
        gl_ctx_set_current(0, 0);
    }
}

// Internal resize callback that updates Window struct and calls user callback
static void framebuffer_size_callback(GLFWwindow* glfw_window, int width, int height) {
    Window* window = (Window*)glfwGetWindowUserPointer(glfw_window);
    // glViewport acts on the current context: only touch it for that window
    if (window && window == g_current) {
        glViewport(0, 0, width, height);
    }
    if (window) {
        window->width = width;
        window->height = height;
        window->pending_resize = 1;

        if (window->resize_callback) {
            window->resize_callback(width, height, window->resize_user_data);
        }
    }
}

static void key_callback(GLFWwindow* h, int key, int scancode, int action, int mods) {
    (void)scancode; (void)mods;
    Window* window = (Window*)glfwGetWindowUserPointer(h);
    if (window) input_state_key(&window->input, key, action);
}

static void char_callback(GLFWwindow* h, unsigned int codepoint) {
    Window* window = (Window*)glfwGetWindowUserPointer(h);
    if (window) input_state_char(&window->input, codepoint);
}

static void mouse_button_callback(GLFWwindow* h, int button, int action, int mods) {
    (void)mods;
    Window* window = (Window*)glfwGetWindowUserPointer(h);
    if (window) input_state_mouse(&window->input, button, action);
}

static void cursor_pos_callback(GLFWwindow* h, double x, double y) {
    Window* window = (Window*)glfwGetWindowUserPointer(h);
    if (window) input_state_mouse_move(&window->input, x, y);
}

static void scroll_callback(GLFWwindow* h, double dx, double dy) {
    Window* window = (Window*)glfwGetWindowUserPointer(h);
    if (window) input_state_scroll(&window->input, dx, dy);
}

static void focus_callback(GLFWwindow* h, int focused) {
    Window* window = (Window*)glfwGetWindowUserPointer(h);
    if (!window) return;
    window->focused = focused;
    window->pending_focus = 1;
    // Keys held while focus is lost never get a release event
    if (!focused) {
        for (int k = 0; k <= GLFW_KEY_LAST; k++) {
            if (window->input.keys[k] & INPUT_DOWN) input_state_key(&window->input, k, GLFW_RELEASE);
        }
        for (int b = 0; b <= GLFW_MOUSE_BUTTON_LAST; b++) {
            if (window->input.mouse[b] & INPUT_DOWN) input_state_mouse(&window->input, b, GLFW_RELEASE);
        }
    }
}

static void error_callback(int error, const char* description) {
    PB_LOG_WARN("GLFW", "%d: %s", error, description);
}

static int g_glfw_initialized = 0;

// GLFW stays initialized after the last window is destroyed: re-initializing
// it in the same process is not reliable on every platform (e.g. the Wayland
// libdecor GTK plugin hangs). It is terminated once, by window_shutdown_platform,
// when the Lua state is closed.

void window_shutdown_platform(void) {
    if (g_glfw_initialized && g_window_count == 0) {
        glfwTerminate();
        g_glfw_initialized = 0;
        gl_ctx_set_current(0, 0);
    }
}

Window* window_create(int width, int height, const char* title) {
    Window* window = (Window*)calloc(1, sizeof(Window));
    if (!window) {
        PB_LOG_ERROR("Window", "out of memory");
        return NULL;
    }
    
    glfwSetErrorCallback(error_callback);

#ifdef __linux__
    // Preload GLFW to avoid needing LD_PRELOAD for some environments
    try_preload_glfw();
#endif

    if (!g_glfw_initialized) {
        if (!glfwInit()) {
            PB_LOG_ERROR("Window", "failed to initialize GLFW");
            free(window);
            return NULL;
        }
        g_glfw_initialized = 1;
    }
    
    // OpenGL version 3.3 Core Profile
    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);
    glfwWindowHint(GLFW_RESIZABLE, GLFW_TRUE);
    
    #ifdef __APPLE__
    glfwWindowHint(GLFW_OPENGL_FORWARD_COMPAT, GL_TRUE);
    #endif
    
    // Share textures/buffers/programs with an existing window, if any
    Window* share = g_current ? g_current : g_windows;
    window->handle = glfwCreateWindow(width, height, title, NULL, share ? share->handle : NULL);
    if (!window->handle) {
        PB_LOG_ERROR("Window", "failed to create window (OpenGL 3.3 core required)");
        free(window);
        return NULL;
    }
    
    window->width = width;
    window->height = height;
    window->title = NULL;  // Set below
    window->is_fullscreen = 0;
    window->windowed_x = 0;
    window->windowed_y = 0;
    window->windowed_w = width;
    window->windowed_h = height;
    window->resize_callback = NULL;
    window->resize_user_data = NULL;
    window->context_id = gl_ctx_new_context_id();
    window->group_id = share ? share->group_id : gl_ctx_new_group_id();
    
    // Store window pointer for callbacks
    glfwSetWindowUserPointer(window->handle, window);
    glfwSetFramebufferSizeCallback(window->handle, framebuffer_size_callback);
    glfwSetKeyCallback(window->handle, key_callback);
    glfwSetCharCallback(window->handle, char_callback);
    glfwSetMouseButtonCallback(window->handle, mouse_button_callback);
    glfwSetScrollCallback(window->handle, scroll_callback);
    glfwSetCursorPosCallback(window->handle, cursor_pos_callback);
    glfwSetWindowFocusCallback(window->handle, focus_callback);
    memset(&window->input, 0, sizeof(window->input));
    window->pending_resize = 0;
    window->pending_focus = 0;
    window->focused = glfwGetWindowAttrib(window->handle, GLFW_FOCUSED);

    Window* previous = g_current;
    glfwMakeContextCurrent(window->handle);
    
    // Load OpenGL function pointers with GLAD
    if (!gladLoaderLoadGL()) {
        PB_LOG_ERROR("Window", "failed to load OpenGL functions (GLAD)");
        glfwDestroyWindow(window->handle);
        free(window);
        set_current(previous);
        return NULL;
    }

    // Register the window and make it current
    window->next = g_windows;
    g_windows = window;
    g_window_count++;
    set_current(window);
    
    // Enable VSync by default
    glfwSwapInterval(1);
    vsync_enabled = 1;
    
    glViewport(0, 0, width, height);
    
    // Store a copy of the title string (caller's string may be freed)
    window->title = strdup(title);

    PB_LOG_INFO("Window", "OpenGL %s | GLSL %s | %s",
                (const char*)glGetString(GL_VERSION),
                (const char*)glGetString(GL_SHADING_LANGUAGE_VERSION),
                (const char*)glGetString(GL_RENDERER));
    
    return window;
}

void window_destroy(Window* window) {
    if (!window) return;

    Window* previous = g_current;

    if (window->handle) {
        // Free this context's GL objects while it is still current
        set_current(window);
        gl_ctx_release_context(window->context_id);
        glfwMakeContextCurrent(NULL);
        glfwDestroyWindow(window->handle);
        window->handle = NULL;
    }

    // Unlink from the live list
    for (Window** it = &g_windows; *it; it = &(*it)->next) {
        if (*it == window) {
            *it = window->next;
            g_window_count--;
            break;
        }
    }

    // Restore the previously current window, or fall back to another live one
    if (previous == window) previous = g_windows;
    g_current = NULL;
    set_current(previous);

    free((void*)window->title);
    window->title = NULL;
    free(window);
}

void window_make_current(Window* window) {
    if (window && window->handle) {
        set_current(window);
    }
}

Window* window_get_current(void) {
    return g_current;
}

int window_count(void) {
    return g_window_count;
}

int window_should_close(Window* window) {
    return glfwWindowShouldClose(window->handle);
}

void window_poll_events(Window* window) {
    (void)window;
    for (Window* w = g_windows; w; w = w->next) {
        input_state_begin_frame(&w->input);
    }
    glfwPollEvents();
    input_gamepads_update();
}

Window* window_list(void) {
    return g_windows;
}

void window_inject_key(Window* window, int key, int action) {
    if (window) input_state_key(&window->input, key, action);
}

void window_inject_mouse_button(Window* window, int button, int action) {
    if (window) input_state_mouse(&window->input, button, action);
}

void window_inject_mouse_position(Window* window, double x, double y) {
    if (window) input_state_mouse_move(&window->input, x, y);
}

void window_get_mouse_position(Window* window, double* x, double* y) {
    *x = 0;
    *y = 0;
    if (!window || !window->handle) return;
    if (window->input.has_mouse_pos) {
        *x = window->input.mouse_x;
        *y = window->input.mouse_y;
    } else {
        glfwGetCursorPos(window->handle, x, y);
    }
}

void window_inject_scroll(Window* window, double dx, double dy) {
    if (window) input_state_scroll(&window->input, dx, dy);
}

void window_inject_char(Window* window, unsigned int codepoint) {
    if (window) input_state_char(&window->input, codepoint);
}

void window_swap_buffers(Window* window) {
    glfwSwapBuffers(window->handle);
}

void window_set_vsync(Window* window, int enabled) {
    (void)window;
    glfwSwapInterval(enabled ? 1 : 0);
    vsync_enabled = enabled;
}

int window_get_vsync(Window* window) {
    (void)window;
    return vsync_enabled;
}

void window_set_fullscreen(Window* window, int fullscreen) {
    if (window->is_fullscreen == fullscreen) return;
    
    if (fullscreen) {
        // Save windowed position and size
        glfwGetWindowPos(window->handle, &window->windowed_x, &window->windowed_y);
        glfwGetWindowSize(window->handle, &window->windowed_w, &window->windowed_h);
        
        // Get primary monitor
        GLFWmonitor* monitor = glfwGetPrimaryMonitor();
        const GLFWvidmode* mode = glfwGetVideoMode(monitor);
        
        glfwSetWindowMonitor(window->handle, monitor, 0, 0, mode->width, mode->height, mode->refreshRate);
        window->is_fullscreen = 1;
    } else {
        // Restore windowed mode
        glfwSetWindowMonitor(window->handle, NULL, 
                            window->windowed_x, window->windowed_y,
                            window->windowed_w, window->windowed_h, 0);
        window->is_fullscreen = 0;
    }
    
    // Re-apply vsync setting
    glfwSwapInterval(vsync_enabled ? 1 : 0);
}

int window_is_fullscreen(Window* window) {
    return window->is_fullscreen;
}

void window_toggle_fullscreen(Window* window) {
    window_set_fullscreen(window, !window->is_fullscreen);
}

void window_set_size(Window* window, int width, int height) {
    glfwSetWindowSize(window->handle, width, height);
    window->width = width;
    window->height = height;
}

void window_get_size(Window* window, int* width, int* height) {
    glfwGetWindowSize(window->handle, width, height);
    window->width = *width;
    window->height = *height;
}

void window_set_position(Window* window, int x, int y) {
    glfwSetWindowPos(window->handle, x, y);
}

void window_get_position(Window* window, int* x, int* y) {
    glfwGetWindowPos(window->handle, x, y);
}

void window_set_title(Window* window, const char* title) {
    glfwSetWindowTitle(window->handle, title);
    free((void*)window->title);
    window->title = strdup(title);
}

void window_set_resize_callback(Window* window, WindowResizeCallback callback, void* user_data) {
    window->resize_callback = callback;
    window->resize_user_data = user_data;
}

void window_focus(Window* window) {
    glfwFocusWindow(window->handle);
}

int window_is_focused(Window* window) {
    return glfwGetWindowAttrib(window->handle, GLFW_FOCUSED);
}

void window_set_resizable(Window* window, int resizable) {
    glfwSetWindowAttrib(window->handle, GLFW_RESIZABLE, resizable ? GLFW_TRUE : GLFW_FALSE);
}

void window_inject_text(Window* window, const char* utf8, size_t len) {
    if (window) input_state_text(&window->input, utf8, len);
}
