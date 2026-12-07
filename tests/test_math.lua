-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

local check = T.check

local near = T.near

check("math table exists", pb.math ~= nil)

-- constants
check("PI exists", type(pb.math.PI) == "number")
check("PI value", near(pb.math.PI, 3.14159265, 0.0001))
check("TAU exists", type(pb.math.TAU) == "number")
check("TAU ~ 2*PI", near(pb.math.TAU, pb.math.PI * 2, 0.0001))
check("HALF_PI exists", type(pb.math.HALF_PI) == "number")
check("HALF_PI ~ PI/2", near(pb.math.HALF_PI, pb.math.PI / 2, 0.0001))

-- lerp
check("lerp 0", near(pb.math.lerp(10, 20, 0), 10))
check("lerp 1", near(pb.math.lerp(10, 20, 1), 20))
check("lerp 0.5", near(pb.math.lerp(10, 20, 0.5), 15))
check("lerp neg", near(pb.math.lerp(0, 100, 0.25), 25))

-- clamp
check("clamp inside", near(pb.math.clamp(5, 0, 10), 5))
check("clamp below", near(pb.math.clamp(-5, 0, 10), 0))
check("clamp above", near(pb.math.clamp(15, 0, 10), 10))

-- radians / degrees
check("radians(180)", near(pb.math.radians(180), pb.math.PI))
check("degrees(PI)", near(pb.math.degrees(pb.math.PI), 180))
check("roundtrip deg", near(pb.math.degrees(pb.math.radians(45)), 45))

-- vectors
local v = pb.math.vec2(3, 4)
check("vec2.x", v.x == 3)
check("vec2.y", v.y == 4)

local v3 = pb.math.vec3(1, 2, 3)
check("vec3.z", v3.z == 3)

local v4 = pb.math.vec4(1, 2, 3, 4)
check("vec4.w", v4.w == 4)

-- vector ops
local va = pb.math.vec2(1, 0)
local vb = pb.math.vec2(0, 1)
local vc = pb.math.vec_add(va, vb)
check("vec_add", vc.x == 1 and vc.y == 1)

local vd = pb.math.vec_sub(vc, va)
check("vec_sub", vd.x == 0 and vd.y == 1)

local vs2 = pb.math.vec_scale(pb.math.vec2(2, 3), 5)
check("vec_scale", vs2.x == 10 and vs2.y == 15)

local vlen = pb.math.vec_length(pb.math.vec2(3, 4))
check("vec_length", near(vlen, 5.0))

local vn = pb.math.vec_normalize(pb.math.vec2(0, 5))
check("vec_normalize", near(vn.x, 0) and near(vn.y, 1.0))

local dot = pb.math.vec_dot(pb.math.vec2(1, 0), pb.math.vec2(0, 1))
check("vec_dot perpendicular", near(dot, 0))
local dot2 = pb.math.vec_dot(pb.math.vec2(1, 0), pb.math.vec2(1, 0))
check("vec_dot parallel", near(dot2, 1))

T.finish()
