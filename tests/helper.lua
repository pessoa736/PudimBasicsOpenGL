-- Minimal test helper shared by tests/test_*.lua
--
-- Each test file is a standalone script run by tests/run.lua from the
-- repository root (so the freshly built ./PudimBasicsGl.so/.dll is found):
--
--   local T = dofile("tests/helper.lua")
--   local pb = T.require_pb()
--   T.check("something works", 1 + 1 == 2)
--   T.finish()
--
-- Exit codes: 0 = passed, 1 = failed, 77 = skipped (no window available).

package.cpath = "./?.so;./?.dll;" .. package.cpath

local T = { passed = 0, failed = 0 }

T.SKIP_CODE = 77

-- PB_TEST_NO_WINDOW=1 runs only the tests that need no OpenGL window
-- (useful on CI machines without a GPU / display, e.g. Windows and macOS).
T.no_window = os.getenv("PB_TEST_NO_WINDOW") == "1"

function T.require_pb()
    local ok, pb = pcall(require, "PudimBasicsGl")
    if not ok then
        print("  FAIL: require PudimBasicsGl: " .. tostring(pb))
        os.exit(1)
    end
    return pb
end

function T.check(name, cond, detail)
    if cond then
        T.passed = T.passed + 1
        print("  OK: " .. name)
    else
        T.failed = T.failed + 1
        print("  FAIL: " .. name .. (detail and (" (" .. tostring(detail) .. ")") or ""))
    end
end

-- Numeric comparison with tolerance (default 5, for 0-255 color channels)
function T.near(a, b, tol)
    tol = tol or 5
    return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= tol
end

-- Compare a pixel against an expected {r, g, b} (alpha ignored)
function T.check_pixel(name, pb, x, y, fb_h, expected, tol)
    local r, g, b = pb.renderer.read_pixel(x, y, fb_h)
    local ok = T.near(r, expected[1], tol) and T.near(g, expected[2], tol) and T.near(b, expected[3], tol)
    T.check(name, ok, string.format("got %d,%d,%d expected %d,%d,%d at %d,%d",
        r, g, b, expected[1], expected[2], expected[3], x, y))
end

-- Skip the whole file when windows are disabled
function T.needs_window()
    if T.no_window then
        print("  SKIP: needs an OpenGL window (PB_TEST_NO_WINDOW=1)")
        os.exit(T.SKIP_CODE)
    end
end

-- Create a window or fail the file
function T.window(pb, w, h, title)
    T.needs_window()
    local win, err = pb.window.create(w, h, title or "test")
    if not win then
        print("  FAIL: could not create window: " .. tostring(err))
        os.exit(1)
    end
    return win
end

-- Common system font locations (Linux, macOS, Windows)
T.FONT_PATHS = {
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/TTF/DejaVuSans.ttf",
    "/usr/share/fonts/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    "/usr/share/fonts/liberation-sans/LiberationSans-Regular.ttf",
    "/usr/share/fonts/truetype/freefont/FreeSans.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "C:/Windows/Fonts/arial.ttf",
}

-- Load the first available system font, or nil
function T.load_font(pb, size)
    for _, path in ipairs(T.FONT_PATHS) do
        local f = pb.text.load(path, size)
        if f then return f end
    end
end

function T.finish()
    print(string.format("RESULT: %d passed, %d failed", T.passed, T.failed))
    os.exit(T.failed > 0 and 1 or 0)
end

return T
