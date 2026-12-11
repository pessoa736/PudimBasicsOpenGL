# PudimBasicsGl - Pudim OpenGL Basics
# Compiles as a shared library (.so/.dll) that can be loaded with require("PudimBasicsGl")
# Compatible with Lua 5.4 and 5.5
# Supports Linux, macOS and Windows (MinGW/MSYS2)
#
# Useful overrides:
#   make LUA_VERSION=5.4                      pick the Lua headers found by pkg-config
#   make LUA_CFLAGS=-I/path/to/lua/include    use a specific Lua installation
#   make test LUA=lua5.4                      interpreter used to run the tests
#   make EXTRA_CFLAGS=-Werror                 extra compiler flags

CC = gcc
CFLAGS = -Wall -Wextra -std=c17 -g -fPIC -O2 $(EXTRA_CFLAGS)
LUA ?= lua

# Detect operating system
ifeq ($(OS),Windows_NT)
    DETECTED_OS := Windows
else
    DETECTED_OS := $(shell uname -s)
endif

# Lua headers via pkg-config (Linux/macOS) - prefer 5.5, fall back to 5.4
ifneq ($(DETECTED_OS),Windows)
    LUA_VERSION ?= $(shell pkg-config --exists lua5.5 2>/dev/null && echo "5.5" || \
                           (pkg-config --exists lua54 2>/dev/null && echo "54") || \
                           (pkg-config --exists lua5.4 2>/dev/null && echo "5.4") || \
                           (pkg-config --exists lua 2>/dev/null && echo "") || echo "5.4")

    # Handle different pkg-config naming conventions
    LUA_PKG = $(shell pkg-config --exists lua$(LUA_VERSION) 2>/dev/null && echo "lua$(LUA_VERSION)" || \
                      (pkg-config --exists lua 2>/dev/null && echo "lua") || echo "")

    ifneq ($(LUA_PKG),)
        LUA_CFLAGS ?= $(shell pkg-config --cflags $(LUA_PKG))
    else
        LUA_CFLAGS ?= -I/usr/local/include -I/usr/include/lua5.4
    endif

    # A Lua C module must NOT link liblua on Linux/macOS: the symbols come from
    # the host interpreter. Linking it would load a second copy of the VM.
    LUA_LDFLAGS ?=
endif

# Platform-specific settings
ifeq ($(DETECTED_OS),Windows)
    # Windows (MinGW/MSYS2): modules link against the Lua DLL
    EXT = .dll
    LDFLAGS = -shared -lglfw3 -lopengl32 -lgdi32 -lm
    # MINGW_PREFIX is set by the MSYS2 shell (/ucrt64, /mingw64, ...)
    MINGW_PREFIX ?= /ucrt64
    LUA_CFLAGS ?= -I$(MINGW_PREFIX)/include
    LUA_LDFLAGS ?= -L$(MINGW_PREFIX)/lib -llua
else ifeq ($(DETECTED_OS),Darwin)
    # macOS (Homebrew): GLFW via pkg-config, unresolved Lua symbols at load time.
    # OpenGL is loaded at runtime by glad, CoreAudio by miniaudio.
    EXT = .so
    BREW_PREFIX := $(shell brew --prefix 2>/dev/null || echo /usr/local)
    GLFW_CFLAGS := $(shell pkg-config --cflags glfw3 2>/dev/null || echo -I$(BREW_PREFIX)/include)
    GLFW_LIBS := $(shell pkg-config --libs glfw3 2>/dev/null || echo -L$(BREW_PREFIX)/lib -lglfw)
    LDFLAGS = -bundle -undefined dynamic_lookup $(GLFW_LIBS) -lm
    PLATFORM_CFLAGS = $(GLFW_CFLAGS)
else
    # Linux/Unix
    EXT = .so
    LDFLAGS = -shared -lglfw -lGL -lm -ldl -lpthread
endif

SRC = src/main.c \
      src/platform/window.c \
      src/platform/input.c \
      src/render/renderer.c \
      src/render/texture.c \
      src/render/camera.c \
      src/audio/audio.c \
      src/core/lua_window.c \
      src/core/lua_renderer.c \
      src/core/lua_time.c \
      src/core/lua_texture.c \
      src/core/lua_input.c \
      src/core/lua_audio.c \
      src/core/lua_text.c \
      src/core/lua_camera.c \
      src/core/lua_shader.c \
      src/core/lua_studio.c \
      src/core/lua_ui.c \
      src/core/lua_math.c \
      src/render/text.c \
      src/render/ui.c \
      src/render/shader.c \
      src/render/gl_context.c \
      src/util/log.c \
      src/util/fs.c \
      external/glad/src/glad.c

# Lua code embedded in the module (the generated headers are committed, so
# LuaRocks builds do not need this rule)
EMBEDDED = src/lua/run_lua.h

HEADERS = $(wildcard src/*/*.h) $(EMBEDDED)

INCLUDES = -Iexternal/glad/include -Iexternal -Isrc $(LUA_CFLAGS) $(PLATFORM_CFLAGS)

# Output library name (platform-dependent extension)
TARGET = PudimBasicsGl$(EXT)

all: $(TARGET)

$(TARGET): $(SRC) $(HEADERS)
	$(CC) $(CFLAGS) $(INCLUDES) $(SRC) $(LDFLAGS) $(LUA_LDFLAGS) -o $(TARGET)
ifeq ($(DETECTED_OS),Windows)
	@echo Built $(TARGET) - use with: lua -e "package.cpath='.\\?.dll;'..package.cpath" your_script.lua
else
	@echo "Built $(TARGET) - use with: lua -e \"package.cpath='./?.so;'..package.cpath\" your_script.lua"
endif

# Without a Lua interpreter (e.g. CI building Lua from source) the committed
# header is kept; tests/test_api.lua checks that it matches run.lua.
src/lua/run_lua.h: src/lua/run.lua scripts/embed_lua.lua
	@if command -v $(LUA) >/dev/null 2>&1; then \
		$(LUA) scripts/embed_lua.lua src/lua/run.lua $@ pb_run_lua; \
	else \
		echo "$(LUA) not found: keeping the committed $@"; touch $@; \
	fi

# Regenerate the LuaLS annotations, docs/api.md and the README API tables
# from api/*.lua
docs:
	$(LUA) scripts/gen_api.lua

# Run the test suite (tests/test_*.lua). Needs a display for the window tests;
# set PB_TEST_NO_WINDOW=1 to run only the headless ones, or use ./run_tests.sh,
# which starts Xvfb when no display is available.
test: all
	$(LUA) tests/run.lua

ifeq ($(DETECTED_OS),Windows)
clean:
	-del /Q PudimBasicsGl.dll 2>nul

install:
	@echo "Manual installation required on Windows. Copy $(TARGET) to your Lua cpath."
else
clean:
	rm -f PudimBasicsGl.so PudimBasicsGl.dll

# Install to Lua's cpath
# Normalizes version number (5.4 or 54 -> 5.4, 5.5 -> 5.5)
INSTALL_VERSION = $(shell echo "$(LUA_VERSION)" | sed 's/^\([0-9]\)\([0-9]\)$$/\1.\2/')
install: $(TARGET)
	@echo "Installing to /usr/local/lib/lua/$(INSTALL_VERSION)/"
	sudo mkdir -p /usr/local/lib/lua/$(INSTALL_VERSION)
	sudo cp $(TARGET) /usr/local/lib/lua/$(INSTALL_VERSION)/
endif

.PHONY: all clean install test docs
