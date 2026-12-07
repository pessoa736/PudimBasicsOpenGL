#include "input.h"
#include <string.h>

void input_state_begin_frame(InputState* s) {
    for (int i = 0; i <= GLFW_KEY_LAST; i++) s->keys[i] &= INPUT_DOWN;
    for (int i = 0; i <= GLFW_MOUSE_BUTTON_LAST; i++) s->mouse[i] &= INPUT_DOWN;
    s->scroll_x = 0;
    s->scroll_y = 0;
    s->text_len = 0;
    s->text[0] = '\0';
}

static void apply(unsigned char* slot, int action) {
    if (action == GLFW_PRESS) {
        if (!(*slot & INPUT_DOWN)) *slot |= INPUT_PRESSED;
        *slot |= INPUT_DOWN;
    } else if (action == GLFW_RELEASE) {
        if (*slot & INPUT_DOWN) *slot |= INPUT_RELEASED;
        *slot &= (unsigned char)~INPUT_DOWN;
    } else if (action == GLFW_REPEAT) {
        *slot |= INPUT_REPEATED | INPUT_DOWN;
    }
}

void input_state_key(InputState* s, int key, int action) {
    if (key < 0 || key > GLFW_KEY_LAST) return;  // GLFW_KEY_UNKNOWN
    apply(&s->keys[key], action);
}

void input_state_mouse(InputState* s, int button, int action) {
    if (button < 0 || button > GLFW_MOUSE_BUTTON_LAST) return;
    apply(&s->mouse[button], action);
}

void input_state_mouse_move(InputState* s, double x, double y) {
    s->mouse_x = x;
    s->mouse_y = y;
    s->has_mouse_pos = 1;
}

void input_state_scroll(InputState* s, double dx, double dy) {
    s->scroll_x += dx;
    s->scroll_y += dy;
}

void input_state_char(InputState* s, unsigned int cp) {
    char buf[4];
    int n;
    if (cp < 0x80) { buf[0] = (char)cp; n = 1; }
    else if (cp < 0x800) {
        buf[0] = (char)(0xC0 | (cp >> 6));
        buf[1] = (char)(0x80 | (cp & 0x3F)); n = 2;
    } else if (cp < 0x10000) {
        if (cp >= 0xD800 && cp <= 0xDFFF) return;
        buf[0] = (char)(0xE0 | (cp >> 12));
        buf[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
        buf[2] = (char)(0x80 | (cp & 0x3F)); n = 3;
    } else if (cp <= 0x10FFFF) {
        buf[0] = (char)(0xF0 | (cp >> 18));
        buf[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
        buf[2] = (char)(0x80 | ((cp >> 6) & 0x3F));
        buf[3] = (char)(0x80 | (cp & 0x3F)); n = 4;
    } else {
        return;
    }
    if (s->text_len + n >= INPUT_TEXT_MAX) return;  // drop overflow
    memcpy(s->text + s->text_len, buf, (size_t)n);
    s->text_len += n;
    s->text[s->text_len] = '\0';
}

void input_state_text(InputState* s, const char* utf8, size_t len) {
    if (s->text_len + len >= INPUT_TEXT_MAX) return;
    memcpy(s->text + s->text_len, utf8, len);
    s->text_len += (int)len;
    s->text[s->text_len] = '\0';
}

int input_state_key_flags(const InputState* s, int key) {
    if (!s || key < 0 || key > GLFW_KEY_LAST) return 0;
    return s->keys[key];
}

int input_state_mouse_flags(const InputState* s, int button) {
    if (!s || button < 0 || button > GLFW_MOUSE_BUTTON_LAST) return 0;
    return s->mouse[button];
}

// ── Gamepads ────────────────────────────────────────────────────────────────

static GLFWgamepadstate g_pad[GLFW_JOYSTICK_LAST + 1];
static unsigned char g_pad_prev[GLFW_JOYSTICK_LAST + 1][GLFW_GAMEPAD_BUTTON_LAST + 1];
static int g_pad_connected[GLFW_JOYSTICK_LAST + 1];

void input_gamepads_update(void) {
    for (int id = 0; id <= GLFW_JOYSTICK_LAST; id++) {
        for (int b = 0; b <= GLFW_GAMEPAD_BUTTON_LAST; b++) {
            g_pad_prev[id][b] = g_pad_connected[id] ? g_pad[id].buttons[b] : GLFW_RELEASE;
        }
        g_pad_connected[id] = glfwJoystickIsGamepad(id) && glfwGetGamepadState(id, &g_pad[id]);
        if (!g_pad_connected[id]) memset(&g_pad[id], 0, sizeof(g_pad[id]));
    }
}

static int valid_pad(int id) {
    return id >= 0 && id <= GLFW_JOYSTICK_LAST && g_pad_connected[id];
}

int input_gamepad_connected(int id) {
    return valid_pad(id);
}

const char* input_gamepad_name(int id) {
    return valid_pad(id) ? glfwGetGamepadName(id) : NULL;
}

float input_gamepad_axis(int id, int axis) {
    if (!valid_pad(id) || axis < 0 || axis > GLFW_GAMEPAD_AXIS_LAST) return 0.0f;
    return g_pad[id].axes[axis];
}

int input_gamepad_button_flags(int id, int button) {
    if (!valid_pad(id) || button < 0 || button > GLFW_GAMEPAD_BUTTON_LAST) return 0;
    int now = g_pad[id].buttons[button] == GLFW_PRESS;
    int before = g_pad_prev[id][button] == GLFW_PRESS;
    int flags = now ? INPUT_DOWN : 0;
    if (now && !before) flags |= INPUT_PRESSED;
    if (!now && before) flags |= INPUT_RELEASED;
    return flags;
}
