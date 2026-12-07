#!/usr/bin/env bash
# Builds the module and runs the test suite (tests/test_*.lua).
# Starts a virtual X server (Xvfb) when no display is available.
#   ./run_tests.sh                 all tests
#   ./run_tests.sh render          only files whose name contains "render"
#   LUA=lua5.4 ./run_tests.sh      pick the interpreter
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR"

LUA="${LUA:-lua}"

xvfb_pid=""
cleanup() {
    if [ -n "$xvfb_pid" ]; then
        kill "$xvfb_pid" 2>/dev/null || true
    fi
}
trap cleanup EXIT

if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "${PB_TEST_NO_WINDOW:-}" != "1" ]; then
    if command -v Xvfb >/dev/null 2>&1; then
        echo "No display detected: starting Xvfb on :99"
        Xvfb :99 -screen 0 1024x768x24 >/dev/null 2>&1 &
        xvfb_pid=$!
        export DISPLAY=:99
        sleep 0.5
    else
        echo "No display and Xvfb not available: running headless tests only"
        export PB_TEST_NO_WINDOW=1
    fi
fi

make
"$LUA" tests/run.lua "$@"
