#ifndef PLATFORM_INPUT_H
#define PLATFORM_INPUT_H

#define GLFW_INCLUDE_NONE
#include <GLFW/glfw3.h>
#include <stddef.h>

// Per-window input state, fed by GLFW callbacks (or by input_inject_* for
// tests). "Frame" = the time between two window.poll_events() calls: the
// pressed/released edges, scroll and typed text are cleared at the start of
// each poll and then refilled by the events it delivers.

#define INPUT_DOWN      0x1
#define INPUT_PRESSED   0x2   // went down during this frame
#define INPUT_RELEASED  0x4   // went up during this frame
#define INPUT_REPEATED  0x8   // OS key repeat during this frame

#define INPUT_TEXT_MAX 256

typedef struct {
    unsigned char keys[GLFW_KEY_LAST + 1];
    unsigned char mouse[GLFW_MOUSE_BUTTON_LAST + 1];
    double scroll_x, scroll_y;
    char text[INPUT_TEXT_MAX];   // UTF-8 typed this frame
    int text_len;
    double mouse_x, mouse_y;     // last cursor position seen by a callback/injection
    int has_mouse_pos;
} InputState;

void input_state_begin_frame(InputState* s);

void input_state_key(InputState* s, int key, int action);       // GLFW_PRESS/RELEASE/REPEAT
void input_state_mouse(InputState* s, int button, int action);
void input_state_mouse_move(InputState* s, double x, double y);
void input_state_scroll(InputState* s, double dx, double dy);
void input_state_char(InputState* s, unsigned int codepoint);
void input_state_text(InputState* s, const char* utf8, size_t len);  // raw UTF-8 bytes

int input_state_key_flags(const InputState* s, int key);         // 0 for invalid keys
int input_state_mouse_flags(const InputState* s, int button);

// ── Gamepads (global, polled once per frame) ─────────────────────────────────
// Ids are 0..GLFW_JOYSTICK_LAST. Only joysticks with a gamepad mapping count.

void input_gamepads_update(void);
int input_gamepad_connected(int id);
const char* input_gamepad_name(int id);
float input_gamepad_axis(int id, int axis);
int input_gamepad_button_flags(int id, int button);

#endif // PLATFORM_INPUT_H
