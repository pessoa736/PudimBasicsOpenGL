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

-- vectors: one constructor for any size
local m = pb.math
local v = m.vec(3, 4)
check("vec 2D x/y", v.x == 3 and v.y == 4 and #v == 2)
check("vec is a list", v[1] == 3 and v[2] == 4)
local v3 = m.vec(1, 2, 3)
check("vec 3D z", v3.z == 3 and #v3 == 3)
local v4 = m.vec(1, 2, 3, 4)
check("vec 4D w", v4.w == 4)
local v6 = m.vec({1, 2, 3, 4, 5, 6})
check("vec from list, 6D", #v6 == 6 and v6[6] == 6)
check("vec from {x, y}", m.vec({x = 5, y = 6}) == m.vec(5, 6))
check("vec 2D has no z", v.z == nil)
check("vec needs a component", not pcall(m.vec))
check("vec rejects strings", not pcall(m.vec, 1, "a"))
local vw = m.vec(1, 2)
vw.y = 7
check("v.y = 7 writes component 2", vw[2] == 7)
check("v.z on a 2D vector is an error", not pcall(function() vw.z = 1 end))
check("tostring(vec)", tostring(m.vec(1, 2.5)) == "Vec(1, 2.5)")

-- vector operators
check("vec + vec", m.vec(1, 0) + m.vec(0, 1) == m.vec(1, 1))
check("vec - vec", m.vec(1, 1) - m.vec(1, 0) == m.vec(0, 1))
check("vec * n", m.vec(2, 3) * 5 == m.vec(10, 15))
check("n * vec", 5 * m.vec(2, 3) == m.vec(10, 15))
check("vec / n", m.vec(2, 4) / 2 == m.vec(1, 2))
check("vec * vec element-wise", m.vec(1, 2, 3) * m.vec(4, 5, 6) == m.vec(4, 10, 18))
check("-vec", -m.vec(1, -2) == m.vec(-1, 2))
check("vec + n", m.vec(1, 2) + 1 == m.vec(2, 3))
check("5D vectors add", m.vec(1, 2, 3, 4, 5) + m.vec(5, 4, 3, 2, 1) == m.vec(6, 6, 6, 6, 6))
check("vec ~= vec of other size", m.vec(1, 2) ~= m.vec(1, 2, 0))
check("sizes must match", not pcall(function() return m.vec(1, 2) + m.vec(1, 2, 3) end))
check("add plain lists", m.add({1, 2}, {3, 4}) == m.vec(4, 6))
check("add numbers", m.add(2, 3) == 5)
check("mul with {x, y}", m.mul({x = 1, y = 2}, 3) == m.vec(3, 6))

-- vector functions
check("length", near(m.length(m.vec(3, 4)), 5.0))
check("v:length()", near(m.vec(3, 4):length(), 5.0))
local vn = m.normalize(m.vec(0, 5))
check("normalize", near(vn.x, 0) and near(vn.y, 1.0))
check("normalize zero stays zero", m.normalize(m.vec(0, 0, 0)) == m.vec(0, 0, 0))
check("dot perpendicular", near(m.dot(m.vec(1, 0), m.vec(0, 1)), 0))
check("dot parallel", near(m.vec(1, 0):dot(m.vec(1, 0)), 1))
check("dot 4D", near(m.dot(m.vec(1, 2, 3, 4), m.vec(1, 1, 1, 1)), 10))
check("cross 3D", m.cross(m.vec(1, 0, 0), m.vec(0, 1, 0)) == m.vec(0, 0, 1))
check("cross 2D is a number", near(m.cross(m.vec(1, 0), m.vec(0, 1)), 1))
check("cross 4D is an error", not pcall(m.cross, m.vec(1, 2, 3, 4), m.vec(1, 2, 3, 4)))
check("distance", near(m.distance(m.vec(1, 1), m.vec(4, 5)), 5))
check("lerp vec", m.lerp(m.vec(0, 0), m.vec(10, 20), 0.5) == m.vec(5, 10))
check("v:lerp", m.vec(0, 0):lerp(m.vec(10, 20), 0.25) == m.vec(2.5, 5))
local a, b, c = m.vec(1, 2, 3):unpack()
check("v:unpack", a == 1 and b == 2 and c == 3)

-- matrices: one flat list, row-major
local A = m.mat(2, 3, 1, 2, 3,
                      4, 5, 6)
check("mat rows/cols", A.rows == 2 and A.cols == 3)
check("mat is a flat list", #A == 6 and A[4] == 4 and type(A[1]) == "number")
check("mat:get", A:get(2, 1) == 4 and A:get(1, 3) == 3)
check("mat from list", m.mat(2, 3, {1, 2, 3, 4, 5, 6}) == A)
check("mat zeros", m.mat(2, 2) == m.mat(2, 2, 0, 0, 0, 0))
check("mat needs rows*cols values", not pcall(m.mat, 2, 2, 1, 2, 3))
check("mat list of the wrong size", not pcall(m.mat, 2, 2, {1, 2, 3}))
check("mat rejects a list of lists", not pcall(m.mat, 2, 2, {{1, 2}, {3, 4}}))
check("mat:set", m.mat(2, 2):set(1, 2, 9):get(1, 2) == 9)
check("mat:get out of range", not pcall(A.get, A, 3, 1))
check("mat:row", A:row(2) == m.vec(4, 5, 6))
check("mat:col", A:col(3) == m.vec(3, 6))
check("tostring(mat)", tostring(m.mat(2, 2, 1, 2, 3, 4)) == "Mat2x2(1, 2; 3, 4)")
check("identity", m.identity(3) == m.mat(3, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1))
check("transpose", A:transpose() == m.mat(3, 2, 1, 4, 2, 5, 3, 6))

-- matrix operators
check("mat + mat", A + A == A * 2)
check("mat - mat", A - A == m.mat(2, 3))
check("n * mat", 2 * A == m.mat(2, 3, 2, 4, 6, 8, 10, 12))
check("mat / n", A / 2 == m.mat(2, 3, 0.5, 1, 1.5, 2, 2.5, 3))
check("mat + n", m.mat(1, 2, 1, 2) + 1 == m.mat(1, 2, 2, 3))
check("-mat", -m.mat(1, 2, 1, -2) == m.mat(1, 2, -1, 2))
check("mat * mat", A * A:transpose() == m.mat(2, 2, 14, 32, 32, 77))
check("mat * identity", A * m.identity(3) == A)
check("mat * mat sizes", not pcall(function() return A * A end))
check("mat + mat sizes", not pcall(function() return A + m.mat(3, 2) end))
check("mat * vec (column)", A * m.vec(1, 1, 1) == m.vec(6, 15))
check("vec * mat (row)", m.vec(1, 1) * A == m.vec(5, 7, 9))
check("mat * vec sizes", not pcall(function() return A * m.vec(1, 1) end))
check("mat + vec is an error", not pcall(function() return A + m.vec(1, 1, 1) end))
local R = m.mat(2, 2, 0, -1, 1, 0)
check("rotation 90°", R * m.vec(1, 0) == m.vec(0, 1))
check("mul(mat, list)", m.mul(R, {1, 0}) == m.vec(0, 1))

-- determinant / inverse
check("determinant 2x2", near(m.determinant(m.mat(2, 2, 4, 7, 2, 6)), 10))
check("determinant 3x3", near(m.mat(3, 3, 2, 0, 1, 1, 3, 2, 1, 1, 2):determinant(), 6))
check("determinant singular", near(m.determinant(m.mat(2, 2, 1, 2, 2, 4)), 0))
check("determinant not square", not pcall(m.determinant, A))
local M = m.mat(3, 3, 2, 0, 1, 1, 3, 2, 1, 1, 2)
local inv = M:inverse()
local I = M * inv
local ok_inv = true
for i = 1, 9 do
    if not near(I[i], m.identity(3)[i], 1e-9) then ok_inv = false end
end
check("M * inverse(M) = I", ok_inv)
local none, err = m.inverse(m.mat(2, 2, 1, 2, 2, 4))
check("inverse of singular is nil, error", none == nil and err == "matrix is singular")

-- a 4x4 matrix goes to shader:set_mat4 as column-major via transpose
local T4 = m.identity(4)
T4:set(1, 4, 10)
check("4x4 translation", T4 * m.vec(1, 2, 3, 1) == m.vec(11, 2, 3, 1))
check("transpose gives column-major for set_mat4", T4:transpose()[13] == 10)

-- deprecated 1.x names still work
check("vec2 default zeros", m.vec2() == m.vec(0, 0))
check("vec2", m.vec2(3, 4).x == 3 and m.vec2(3, 4).y == 4)
check("vec3", m.vec3(1, 2, 3).z == 3)
check("vec4", m.vec4(1, 2, 3, 4).w == 4)
check("vec_add", m.vec_add(m.vec2(1, 0), m.vec2(0, 1)) == m.vec(1, 1))
check("vec_add with {x, y}", m.vec_add({x = 1, y = 2}, {x = 3, y = 4}).y == 6)
check("vec_sub", m.vec_sub(m.vec2(1, 1), m.vec2(1, 0)) == m.vec(0, 1))
check("vec_scale", m.vec_scale(m.vec2(2, 3), 5) == m.vec(10, 15))
check("vec_scale needs a vector", not pcall(m.vec_scale, 2, 3))
check("vec_length", near(m.vec_length(m.vec2(3, 4)), 5))
check("vec_normalize", m.vec_normalize(m.vec2(0, 5)) == m.vec(0, 1))
check("vec_dot", near(m.vec_dot(m.vec2(1, 0), m.vec2(1, 0)), 1))

T.finish()
