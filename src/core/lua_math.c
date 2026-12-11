/*
 * pb.math: scalar helpers, N-dimensional vectors and NxM matrices.
 *
 * A vector is a plain Lua list {c1, c2, ..., cN} with the metatable
 * "PudimBasicsGl.Vec" (v.x, v.y, v.z, v.w read and write components 1-4).
 *
 * A matrix is ONE flat Lua list of rows*cols numbers in row-major order
 * (element (i, j) is m[(i - 1) * cols + j]) plus the fields `rows` and
 * `cols`, with the metatable "PudimBasicsGl.Mat".
 *
 * add/sub/mul/div (and the + - * / operators) accept any mix of numbers,
 * vectors and matrices. Plain lists ({1, 2}) and {x=, y=, z=, w=} tables are
 * accepted wherever a vector is expected.
 */
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <math.h>
#include <limits.h>
#include <stdio.h>
#include <string.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

#define VEC_METATABLE "PudimBasicsGl.Vec"
#define MAT_METATABLE "PudimBasicsGl.Mat"
#define MAT_MAX_ELEMENTS (1 << 24)
#define SINGULAR_EPS 1e-12
#define NORMALIZE_EPS 1e-12

// ── Operands ────────────────────────────────────────────────────────────────

typedef enum { OP_SCALAR, OP_VEC, OP_MAT } OpKind;

typedef struct {
    OpKind kind;
    int idx;               // absolute stack index of the table
    lua_Number scalar;     // OP_SCALAR
    lua_Integer n;         // number of elements (vec: N, mat: rows * cols)
    lua_Integer rows, cols;
    int named;             // a plain {x=, y=, z=, w=} table
} Operand;

static const char* const AXIS_NAMES[4] = { "x", "y", "z", "w" };

static int has_metatable(lua_State* L, int idx, const char* name) {
    if (!lua_getmetatable(L, idx)) return 0;
    luaL_getmetatable(L, name);
    int same = lua_rawequal(L, -1, -2);
    lua_pop(L, 2);
    return same;
}

static lua_Integer raw_int_field(lua_State* L, int idx, const char* key) {
    lua_pushstring(L, key);
    lua_rawget(L, idx);
    lua_Integer v = lua_tointeger(L, -1);
    lua_pop(L, 1);
    return v;
}

// Reads argument `idx` as a number, a vector or a matrix
static Operand read_operand(lua_State* L, int idx) {
    Operand o;
    memset(&o, 0, sizeof o);
    idx = lua_absindex(L, idx);
    o.idx = idx;
    int t = lua_type(L, idx);
    if (t == LUA_TNUMBER) {
        o.kind = OP_SCALAR;
        o.scalar = lua_tonumber(L, idx);
        return o;
    }
    if (t != LUA_TTABLE) {
        luaL_typeerror(L, idx, "number, vector or matrix");
        return o;
    }
    if (has_metatable(L, idx, MAT_METATABLE)) {
        o.kind = OP_MAT;
        o.rows = raw_int_field(L, idx, "rows");
        o.cols = raw_int_field(L, idx, "cols");
        if (o.rows < 1 || o.cols < 1) luaL_argerror(L, idx, "matrix without valid rows/cols");
        o.n = o.rows * o.cols;
        return o;
    }
    o.kind = OP_VEC;
    o.n = (lua_Integer)lua_rawlen(L, idx);
    if (o.n == 0) {
        // {x=, y=, ...}: count the consecutive named components
        for (int i = 0; i < 4; i++) {
            lua_getfield(L, idx, AXIS_NAMES[i]);
            int present = !lua_isnil(L, -1);
            lua_pop(L, 1);
            if (!present) break;
            o.n = i + 1;
        }
        o.named = 1;
        if (o.n == 0) luaL_argerror(L, idx, "empty vector");
    }
    return o;
}

static Operand check_vec(lua_State* L, int idx) {
    Operand o = read_operand(L, idx);
    if (o.kind != OP_VEC) luaL_typeerror(L, idx, "vector");
    return o;
}

static Operand check_mat(lua_State* L, int idx) {
    Operand o = read_operand(L, idx);
    if (o.kind != OP_MAT) luaL_typeerror(L, idx, "matrix");
    return o;
}

// Element i (1-based) of an operand; a scalar is the same for every i
static lua_Number op_get(lua_State* L, const Operand* o, lua_Integer i) {
    if (o->kind == OP_SCALAR) return o->scalar;
    if (o->named) lua_getfield(L, o->idx, AXIS_NAMES[i - 1]);
    else lua_rawgeti(L, o->idx, i);
    int isnum;
    lua_Number v = lua_tonumberx(L, -1, &isnum);
    lua_pop(L, 1);
    if (!isnum) luaL_error(L, "element %d of the %s is not a number", (int)i,
                           o->kind == OP_MAT ? "matrix" : "vector");
    return v;
}

// Element (i, j) of a matrix, both 1-based
static lua_Number mat_at(lua_State* L, const Operand* m, lua_Integer i, lua_Integer j) {
    return op_get(L, m, (i - 1) * m->cols + j);
}

// ── Constructors (leave the new table on top, return its index) ────────────

static int new_vec(lua_State* L, lua_Integer n) {
    lua_createtable(L, (int)n, 0);
    luaL_setmetatable(L, VEC_METATABLE);
    return lua_gettop(L);
}

static int new_mat(lua_State* L, lua_Integer rows, lua_Integer cols) {
    lua_createtable(L, (int)(rows * cols), 2);
    lua_pushinteger(L, rows);
    lua_setfield(L, -2, "rows");
    lua_pushinteger(L, cols);
    lua_setfield(L, -2, "cols");
    luaL_setmetatable(L, MAT_METATABLE);
    return lua_gettop(L);
}

static void check_mat_size(lua_State* L, lua_Integer rows, lua_Integer cols) {
    luaL_argcheck(L, rows >= 1, 1, "rows must be at least 1");
    luaL_argcheck(L, cols >= 1, 2, "cols must be at least 1");
    luaL_argcheck(L, rows <= MAT_MAX_ELEMENTS / cols, 2, "matrix too large");
}

// pudim.math.vec(c1, c2, ..., cN) / pudim.math.vec(list) -> Vec
static int l_math_vec(lua_State* L) {
    int nargs = lua_gettop(L);
    if (nargs == 1 && lua_istable(L, 1)) {
        Operand src = read_operand(L, 1);
        if (src.kind != OP_VEC) luaL_typeerror(L, 1, "list of numbers");
        int res = new_vec(L, src.n);
        for (lua_Integer i = 1; i <= src.n; i++) {
            lua_pushnumber(L, op_get(L, &src, i));
            lua_rawseti(L, res, i);
        }
        return 1;
    }
    luaL_argcheck(L, nargs >= 1, 1, "a vector needs at least one component");
    int res = new_vec(L, nargs);
    for (int i = 1; i <= nargs; i++) {
        lua_pushnumber(L, luaL_checknumber(L, i));
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.mat(rows, cols, [values | v1, v2, ...]) -> Mat (zeros by default)
static int l_math_mat(lua_State* L) {
    lua_Integer rows = luaL_checkinteger(L, 1);
    lua_Integer cols = luaL_checkinteger(L, 2);
    check_mat_size(L, rows, cols);
    lua_Integer n = rows * cols;
    int nargs = lua_gettop(L);

    if (nargs >= 3 && lua_istable(L, 3)) {
        luaL_argcheck(L, nargs == 3, 4, "pass the values as one list or as numbers, not both");
        lua_Integer len = (lua_Integer)lua_rawlen(L, 3);
        if (len != n) {
            return luaL_error(L, "a %dx%d matrix needs %d values, the list has %d",
                              (int)rows, (int)cols, (int)n, (int)len);
        }
        int res = new_mat(L, rows, cols);
        for (lua_Integer i = 1; i <= n; i++) {
            lua_rawgeti(L, 3, i);
            int isnum;
            lua_Number v = lua_tonumberx(L, -1, &isnum);
            lua_pop(L, 1);
            if (!isnum) return luaL_error(L, "value %d of the matrix is not a number", (int)i);
            lua_pushnumber(L, v);
            lua_rawseti(L, res, i);
        }
        return 1;
    }

    if (nargs > 2 && nargs - 2 != n) {
        return luaL_error(L, "a %dx%d matrix needs %d values, got %d",
                          (int)rows, (int)cols, (int)n, nargs - 2);
    }
    int res = new_mat(L, rows, cols);
    for (lua_Integer i = 1; i <= n; i++) {
        lua_pushnumber(L, nargs > 2 ? luaL_checknumber(L, (int)(i + 2)) : 0.0);
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.identity(n) -> Mat (n x n)
static int l_math_identity(lua_State* L) {
    lua_Integer n = luaL_checkinteger(L, 1);
    check_mat_size(L, n, n);
    int res = new_mat(L, n, n);
    for (lua_Integer i = 1; i <= n * n; i++) {
        lua_pushnumber(L, ((i - 1) % (n + 1)) == 0 ? 1.0 : 0.0);
        lua_rawseti(L, res, i);
    }
    return 1;
}

// ── Element-wise arithmetic ─────────────────────────────────────────────────

static const char* kind_name(OpKind k) {
    return k == OP_SCALAR ? "number" : (k == OP_VEC ? "vector" : "matrix");
}

// Checks that a and b can be combined element by element and pushes an empty
// result of the right shape. Returns the number of elements, or 0 when both
// are numbers (nothing is pushed then).
static lua_Integer push_elementwise_result(lua_State* L, const Operand* a, const Operand* b,
                                           const char* what) {
    if (a->kind == OP_SCALAR && b->kind == OP_SCALAR) return 0;
    const Operand* shape = a->kind == OP_SCALAR ? b : a;
    if (a->kind != OP_SCALAR && b->kind != OP_SCALAR) {
        if (a->kind != b->kind) {
            luaL_error(L, "cannot %s a %s and a %s", what, kind_name(a->kind), kind_name(b->kind));
        }
        if (a->kind == OP_VEC && a->n != b->n) {
            luaL_error(L, "cannot %s vectors of %d and %d components", what, (int)a->n, (int)b->n);
        }
        if (a->kind == OP_MAT && (a->rows != b->rows || a->cols != b->cols)) {
            luaL_error(L, "cannot %s a %dx%d matrix and a %dx%d matrix", what,
                       (int)a->rows, (int)a->cols, (int)b->rows, (int)b->cols);
        }
    }
    if (shape->kind == OP_MAT) new_mat(L, shape->rows, shape->cols);
    else new_vec(L, shape->n);
    return shape->n;
}

typedef lua_Number (*BinaryOp)(lua_Number, lua_Number);
static lua_Number bin_add(lua_Number a, lua_Number b) { return a + b; }
static lua_Number bin_sub(lua_Number a, lua_Number b) { return a - b; }
static lua_Number bin_mul(lua_Number a, lua_Number b) { return a * b; }
static lua_Number bin_div(lua_Number a, lua_Number b) { return a / b; }

static int elementwise(lua_State* L, const Operand* a, const Operand* b, BinaryOp f, const char* what) {
    lua_Integer n = push_elementwise_result(L, a, b, what);
    if (n == 0) {
        lua_pushnumber(L, f(a->scalar, b->scalar));
        return 1;
    }
    int res = lua_gettop(L);
    for (lua_Integer i = 1; i <= n; i++) {
        lua_pushnumber(L, f(op_get(L, a, i), op_get(L, b, i)));
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.add(a, b) -> number|Vec|Mat
static int l_math_add(lua_State* L) {
    Operand a = read_operand(L, 1), b = read_operand(L, 2);
    return elementwise(L, &a, &b, bin_add, "add");
}

// pudim.math.sub(a, b) -> number|Vec|Mat
static int l_math_sub(lua_State* L) {
    Operand a = read_operand(L, 1), b = read_operand(L, 2);
    return elementwise(L, &a, &b, bin_sub, "subtract");
}

// pudim.math.div(a, b) -> number|Vec|Mat (element by element)
static int l_math_div(lua_State* L) {
    Operand a = read_operand(L, 1), b = read_operand(L, 2);
    return elementwise(L, &a, &b, bin_div, "divide");
}

// pudim.math.mul(a, b) -> number|Vec|Mat
//   mat * mat: matrix product     mat * vec: vec as a column
//   vec * mat: vec as a row       anything else: element by element
static int l_math_mul(lua_State* L) {
    Operand a = read_operand(L, 1), b = read_operand(L, 2);

    if (a.kind == OP_MAT && b.kind == OP_MAT) {
        if (a.cols != b.rows) {
            return luaL_error(L, "cannot multiply a %dx%d matrix by a %dx%d matrix (columns of the first must equal rows of the second)",
                              (int)a.rows, (int)a.cols, (int)b.rows, (int)b.cols);
        }
        int res = new_mat(L, a.rows, b.cols);
        for (lua_Integer i = 1; i <= a.rows; i++) {
            for (lua_Integer j = 1; j <= b.cols; j++) {
                lua_Number sum = 0;
                for (lua_Integer k = 1; k <= a.cols; k++) sum += mat_at(L, &a, i, k) * mat_at(L, &b, k, j);
                lua_pushnumber(L, sum);
                lua_rawseti(L, res, (i - 1) * b.cols + j);
            }
        }
        return 1;
    }
    if (a.kind == OP_MAT && b.kind == OP_VEC) {
        if (a.cols != b.n) {
            return luaL_error(L, "cannot multiply a %dx%d matrix by a vector of %d components",
                              (int)a.rows, (int)a.cols, (int)b.n);
        }
        int res = new_vec(L, a.rows);
        for (lua_Integer i = 1; i <= a.rows; i++) {
            lua_Number sum = 0;
            for (lua_Integer k = 1; k <= a.cols; k++) sum += mat_at(L, &a, i, k) * op_get(L, &b, k);
            lua_pushnumber(L, sum);
            lua_rawseti(L, res, i);
        }
        return 1;
    }
    if (a.kind == OP_VEC && b.kind == OP_MAT) {
        if (a.n != b.rows) {
            return luaL_error(L, "cannot multiply a vector of %d components by a %dx%d matrix",
                              (int)a.n, (int)b.rows, (int)b.cols);
        }
        int res = new_vec(L, b.cols);
        for (lua_Integer j = 1; j <= b.cols; j++) {
            lua_Number sum = 0;
            for (lua_Integer k = 1; k <= b.rows; k++) sum += op_get(L, &a, k) * mat_at(L, &b, k, j);
            lua_pushnumber(L, sum);
            lua_rawseti(L, res, j);
        }
        return 1;
    }
    return elementwise(L, &a, &b, bin_mul, "multiply");
}

// __unm
static int l_math_unm(lua_State* L) {
    Operand a = read_operand(L, 1);
    Operand minus_one;
    memset(&minus_one, 0, sizeof minus_one);
    minus_one.kind = OP_SCALAR;
    minus_one.scalar = -1;
    return elementwise(L, &a, &minus_one, bin_mul, "negate");
}

// __eq: same kind, same shape, same elements
static int l_math_eq(lua_State* L) {
    Operand a = read_operand(L, 1), b = read_operand(L, 2);
    int equal = a.kind == b.kind && a.n == b.n && a.rows == b.rows && a.cols == b.cols;
    for (lua_Integer i = 1; equal && i <= a.n; i++) {
        equal = op_get(L, &a, i) == op_get(L, &b, i);
    }
    lua_pushboolean(L, equal);
    return 1;
}

// ── Scalar helpers (lerp also works on vectors and matrices) ───────────────

// pudim.math.lerp(a, b, t) -> number|Vec|Mat
static int l_math_lerp(lua_State* L) {
    Operand a = read_operand(L, 1), b = read_operand(L, 2);
    lua_Number t = luaL_checknumber(L, 3);
    lua_Integer n = push_elementwise_result(L, &a, &b, "interpolate");
    if (n == 0) {
        lua_pushnumber(L, a.scalar + (b.scalar - a.scalar) * t);
        return 1;
    }
    int res = lua_gettop(L);
    for (lua_Integer i = 1; i <= n; i++) {
        lua_Number x = op_get(L, &a, i), y = op_get(L, &b, i);
        lua_pushnumber(L, x + (y - x) * t);
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.clamp(value, min, max) -> number
static int l_math_clamp(lua_State* L) {
    double value = luaL_checknumber(L, 1);
    double min = luaL_checknumber(L, 2);
    double max = luaL_checknumber(L, 3);

    if (value < min) value = min;
    if (value > max) value = max;

    lua_pushnumber(L, value);
    return 1;
}

// pudim.math.radians(degrees) -> number
static int l_math_radians(lua_State* L) {
    double degrees = luaL_checknumber(L, 1);
    lua_pushnumber(L, degrees * M_PI / 180.0);
    return 1;
}

// pudim.math.degrees(radians) -> number
static int l_math_degrees(lua_State* L) {
    double radians = luaL_checknumber(L, 1);
    lua_pushnumber(L, radians * 180.0 / M_PI);
    return 1;
}

// ── Vector functions ────────────────────────────────────────────────────────

static void check_same_size(lua_State* L, const Operand* a, const Operand* b, const char* what) {
    if (a->n != b->n) {
        luaL_error(L, "%s needs vectors of the same size (got %d and %d components)",
                   what, (int)a->n, (int)b->n);
    }
}

// pudim.math.dot(a, b) -> number
static int l_math_dot(lua_State* L) {
    Operand a = check_vec(L, 1), b = check_vec(L, 2);
    check_same_size(L, &a, &b, "dot");
    lua_Number sum = 0;
    for (lua_Integer i = 1; i <= a.n; i++) sum += op_get(L, &a, i) * op_get(L, &b, i);
    lua_pushnumber(L, sum);
    return 1;
}

// pudim.math.cross(a, b) -> Vec (3D) | number (2D: z of the 3D cross product)
static int l_math_cross(lua_State* L) {
    Operand a = check_vec(L, 1), b = check_vec(L, 2);
    check_same_size(L, &a, &b, "cross");
    if (a.n == 2) {
        lua_pushnumber(L, op_get(L, &a, 1) * op_get(L, &b, 2) - op_get(L, &a, 2) * op_get(L, &b, 1));
        return 1;
    }
    if (a.n != 3) return luaL_error(L, "cross needs 2D or 3D vectors (got %d components)", (int)a.n);
    lua_Number ax = op_get(L, &a, 1), ay = op_get(L, &a, 2), az = op_get(L, &a, 3);
    lua_Number bx = op_get(L, &b, 1), by = op_get(L, &b, 2), bz = op_get(L, &b, 3);
    int res = new_vec(L, 3);
    lua_pushnumber(L, ay * bz - az * by); lua_rawseti(L, res, 1);
    lua_pushnumber(L, az * bx - ax * bz); lua_rawseti(L, res, 2);
    lua_pushnumber(L, ax * by - ay * bx); lua_rawseti(L, res, 3);
    return 1;
}

static lua_Number vec_length(lua_State* L, const Operand* v) {
    lua_Number sum = 0;
    for (lua_Integer i = 1; i <= v->n; i++) {
        lua_Number c = op_get(L, v, i);
        sum += c * c;
    }
    return sqrt(sum);
}

// pudim.math.length(v) -> number
static int l_math_length(lua_State* L) {
    Operand v = check_vec(L, 1);
    lua_pushnumber(L, vec_length(L, &v));
    return 1;
}

// pudim.math.normalize(v) -> Vec (a zero vector stays zero)
static int l_math_normalize(lua_State* L) {
    Operand v = check_vec(L, 1);
    lua_Number len = vec_length(L, &v);
    int res = new_vec(L, v.n);
    for (lua_Integer i = 1; i <= v.n; i++) {
        lua_Number c = op_get(L, &v, i);
        lua_pushnumber(L, len > NORMALIZE_EPS ? c / len : c);
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.distance(a, b) -> number
static int l_math_distance(lua_State* L) {
    Operand a = check_vec(L, 1), b = check_vec(L, 2);
    check_same_size(L, &a, &b, "distance");
    lua_Number sum = 0;
    for (lua_Integer i = 1; i <= a.n; i++) {
        lua_Number d = op_get(L, &a, i) - op_get(L, &b, i);
        sum += d * d;
    }
    lua_pushnumber(L, sqrt(sum));
    return 1;
}

// v:unpack() / m:unpack() -> c1, c2, ...
static int l_math_unpack(lua_State* L) {
    Operand o = read_operand(L, 1);
    if (o.kind == OP_SCALAR) luaL_typeerror(L, 1, "vector or matrix");
    if (o.n > INT_MAX || !lua_checkstack(L, (int)o.n)) return luaL_error(L, "too many values to unpack");
    for (lua_Integer i = 1; i <= o.n; i++) lua_pushnumber(L, op_get(L, &o, i));
    return (int)o.n;
}

// ── Matrix functions ────────────────────────────────────────────────────────

static void check_index(lua_State* L, int arg, lua_Integer i, lua_Integer max, const char* what) {
    if (i < 1 || i > max) {
        luaL_error(L, "bad argument #%d (%s %d out of range 1..%d)", arg, what, (int)i, (int)max);
    }
}

// m:get(i, j) -> number
static int l_math_mat_get(lua_State* L) {
    Operand m = check_mat(L, 1);
    lua_Integer i = luaL_checkinteger(L, 2), j = luaL_checkinteger(L, 3);
    check_index(L, 2, i, m.rows, "row");
    check_index(L, 3, j, m.cols, "column");
    lua_pushnumber(L, mat_at(L, &m, i, j));
    return 1;
}

// m:set(i, j, value) -> m
static int l_math_mat_set(lua_State* L) {
    Operand m = check_mat(L, 1);
    lua_Integer i = luaL_checkinteger(L, 2), j = luaL_checkinteger(L, 3);
    lua_Number v = luaL_checknumber(L, 4);
    check_index(L, 2, i, m.rows, "row");
    check_index(L, 3, j, m.cols, "column");
    lua_pushnumber(L, v);
    lua_rawseti(L, 1, (i - 1) * m.cols + j);
    lua_settop(L, 1);
    return 1;
}

// m:row(i) -> Vec
static int l_math_mat_row(lua_State* L) {
    Operand m = check_mat(L, 1);
    lua_Integer i = luaL_checkinteger(L, 2);
    check_index(L, 2, i, m.rows, "row");
    int res = new_vec(L, m.cols);
    for (lua_Integer j = 1; j <= m.cols; j++) {
        lua_pushnumber(L, mat_at(L, &m, i, j));
        lua_rawseti(L, res, j);
    }
    return 1;
}

// m:col(j) -> Vec
static int l_math_mat_col(lua_State* L) {
    Operand m = check_mat(L, 1);
    lua_Integer j = luaL_checkinteger(L, 2);
    check_index(L, 2, j, m.cols, "column");
    int res = new_vec(L, m.rows);
    for (lua_Integer i = 1; i <= m.rows; i++) {
        lua_pushnumber(L, mat_at(L, &m, i, j));
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.transpose(m) -> Mat (cols x rows)
static int l_math_transpose(lua_State* L) {
    Operand m = check_mat(L, 1);
    int res = new_mat(L, m.cols, m.rows);
    for (lua_Integer i = 1; i <= m.rows; i++) {
        for (lua_Integer j = 1; j <= m.cols; j++) {
            lua_pushnumber(L, mat_at(L, &m, i, j));
            lua_rawseti(L, res, (j - 1) * m.rows + i);
        }
    }
    return 1;
}

// Copies a square matrix into a scratch buffer owned by Lua (freed by the GC
// even if an error is raised). The buffer stays on the stack.
static lua_Number* square_buffer(lua_State* L, const Operand* m, const char* what, lua_Integer width) {
    if (m->rows != m->cols) {
        luaL_error(L, "%s needs a square matrix (got %dx%d)", what, (int)m->rows, (int)m->cols);
    }
    lua_Integer n = m->rows;
    lua_Number* buf = (lua_Number*)lua_newuserdatauv(L, (size_t)(n * width) * sizeof(lua_Number), 0);
    for (lua_Integer i = 0; i < n; i++) {
        for (lua_Integer j = 0; j < n; j++) buf[i * width + j] = mat_at(L, m, i + 1, j + 1);
    }
    return buf;
}

// pudim.math.determinant(m) -> number
static int l_math_determinant(lua_State* L) {
    Operand m = check_mat(L, 1);
    lua_Integer n = m.rows;
    lua_Number* a = square_buffer(L, &m, "determinant", n);
    lua_Number det = 1;
    for (lua_Integer c = 0; c < n; c++) {
        lua_Integer pivot = c;
        for (lua_Integer r = c + 1; r < n; r++) {
            if (fabs(a[r * n + c]) > fabs(a[pivot * n + c])) pivot = r;
        }
        if (a[pivot * n + c] == 0) {
            lua_pushnumber(L, 0);
            return 1;
        }
        if (pivot != c) {
            for (lua_Integer k = 0; k < n; k++) {
                lua_Number tmp = a[c * n + k]; a[c * n + k] = a[pivot * n + k]; a[pivot * n + k] = tmp;
            }
            det = -det;
        }
        det *= a[c * n + c];
        for (lua_Integer r = c + 1; r < n; r++) {
            lua_Number f = a[r * n + c] / a[c * n + c];
            for (lua_Integer k = c; k < n; k++) a[r * n + k] -= f * a[c * n + k];
        }
    }
    lua_pushnumber(L, det);
    return 1;
}

// pudim.math.inverse(m) -> Mat | nil, "matrix is singular"
static int l_math_inverse(lua_State* L) {
    Operand m = check_mat(L, 1);
    lua_Integer n = m.rows, w = 2 * n;
    lua_Number* a = square_buffer(L, &m, "inverse", w);  // [ m | I ]
    for (lua_Integer i = 0; i < n; i++) {
        for (lua_Integer j = 0; j < n; j++) a[i * w + n + j] = (i == j) ? 1.0 : 0.0;
    }
    for (lua_Integer c = 0; c < n; c++) {
        lua_Integer pivot = c;
        for (lua_Integer r = c + 1; r < n; r++) {
            if (fabs(a[r * w + c]) > fabs(a[pivot * w + c])) pivot = r;
        }
        if (fabs(a[pivot * w + c]) < SINGULAR_EPS) {
            lua_pushnil(L);
            lua_pushliteral(L, "matrix is singular");
            return 2;
        }
        if (pivot != c) {
            for (lua_Integer k = 0; k < w; k++) {
                lua_Number tmp = a[c * w + k]; a[c * w + k] = a[pivot * w + k]; a[pivot * w + k] = tmp;
            }
        }
        lua_Number p = a[c * w + c];
        for (lua_Integer k = 0; k < w; k++) a[c * w + k] /= p;
        for (lua_Integer r = 0; r < n; r++) {
            if (r == c) continue;
            lua_Number f = a[r * w + c];
            if (f == 0) continue;
            for (lua_Integer k = 0; k < w; k++) a[r * w + k] -= f * a[c * w + k];
        }
    }
    int res = new_mat(L, n, n);
    for (lua_Integer i = 0; i < n; i++) {
        for (lua_Integer j = 0; j < n; j++) {
            lua_pushnumber(L, a[i * w + n + j]);
            lua_rawseti(L, res, i * n + j + 1);
        }
    }
    return 1;
}

// ── Metamethods ─────────────────────────────────────────────────────────────

static void add_number(luaL_Buffer* b, lua_Number v) {
    char s[64];
    snprintf(s, sizeof s, "%.14g", (double)v);
    luaL_addstring(b, s);
}

// tostring(v) -> "Vec(1, 2, 3)"
static int l_vec_tostring(lua_State* L) {
    Operand v = read_operand(L, 1);
    luaL_Buffer b;
    luaL_buffinit(L, &b);
    luaL_addstring(&b, "Vec(");
    for (lua_Integer i = 1; i <= v.n; i++) {
        if (i > 1) luaL_addstring(&b, ", ");
        lua_rawgeti(L, 1, i);
        lua_Number c = lua_tonumber(L, -1);
        lua_pop(L, 1);
        add_number(&b, c);
    }
    luaL_addchar(&b, ')');
    luaL_pushresult(&b);
    return 1;
}

// tostring(m) -> "Mat2x3(1, 2, 3; 4, 5, 6)"
static int l_mat_tostring(lua_State* L) {
    Operand m = read_operand(L, 1);
    luaL_Buffer b;
    luaL_buffinit(L, &b);
    char head[64];
    snprintf(head, sizeof head, "Mat%dx%d(", (int)m.rows, (int)m.cols);
    luaL_addstring(&b, head);
    for (lua_Integer i = 1; i <= m.n; i++) {
        if (i > 1) luaL_addstring(&b, ((i - 1) % m.cols == 0) ? "; " : ", ");
        lua_rawgeti(L, 1, i);
        lua_Number c = lua_tonumber(L, -1);
        lua_pop(L, 1);
        add_number(&b, c);
    }
    luaL_addchar(&b, ')');
    luaL_pushresult(&b);
    return 1;
}

static int axis_of(lua_State* L, int key) {
    if (lua_type(L, key) != LUA_TSTRING) return 0;
    size_t len;
    const char* k = lua_tolstring(L, key, &len);
    if (len != 1) return 0;
    switch (k[0]) {
        case 'x': return 1;
        case 'y': return 2;
        case 'z': return 3;
        case 'w': return 4;
        default:  return 0;
    }
}

// v.x / v.y / v.z / v.w, then the methods (upvalue 1)
static int l_vec_index(lua_State* L) {
    int axis = axis_of(L, 2);
    if (axis) {
        lua_rawgeti(L, 1, axis);
        return 1;
    }
    lua_pushvalue(L, 2);
    lua_rawget(L, lua_upvalueindex(1));
    return 1;
}

// v.x = 1 writes component 1; any other new key is stored as is
static int l_vec_newindex(lua_State* L) {
    int axis = axis_of(L, 2);
    if (axis) {
        lua_Integer n = (lua_Integer)lua_rawlen(L, 1);
        if (axis > n) {
            return luaL_error(L, "vector has %d components, cannot set '%s'", (int)n, lua_tostring(L, 2));
        }
        lua_pushnumber(L, luaL_checknumber(L, 3));
        lua_rawseti(L, 1, axis);
        return 0;
    }
    lua_settop(L, 3);
    lua_rawset(L, 1);
    return 0;
}

// ── Deprecated 1.x names (thin wrappers, removed in 2.0) ───────────────────

static int vec_from_args(lua_State* L, int n) {
    lua_settop(L, n);  // missing components become nil (0), and the result goes above them
    int res = new_vec(L, n);
    for (int i = 1; i <= n; i++) {
        lua_pushnumber(L, luaL_optnumber(L, i, 0.0));
        lua_rawseti(L, res, i);
    }
    return 1;
}

// pudim.math.vec2(x?, y?) -> Vec (deprecated: vec(x, y))
static int l_math_vec2(lua_State* L) { return vec_from_args(L, 2); }
// pudim.math.vec3(x?, y?, z?) -> Vec (deprecated: vec(x, y, z))
static int l_math_vec3(lua_State* L) { return vec_from_args(L, 3); }
// pudim.math.vec4(x?, y?, z?, w?) -> Vec (deprecated: vec(x, y, z, w))
static int l_math_vec4(lua_State* L) { return vec_from_args(L, 4); }

// pudim.math.vec_scale(v, scalar) -> Vec (deprecated: v * scalar)
static int l_math_vec_scale(lua_State* L) {
    check_vec(L, 1);
    luaL_checknumber(L, 2);
    return l_math_mul(L);
}

// ── Registration ────────────────────────────────────────────────────────────

static const luaL_Reg math_funcs[] = {
    {"lerp", l_math_lerp},
    {"clamp", l_math_clamp},
    {"radians", l_math_radians},
    {"degrees", l_math_degrees},
    {"vec", l_math_vec},
    {"mat", l_math_mat},
    {"identity", l_math_identity},
    {"add", l_math_add},
    {"sub", l_math_sub},
    {"mul", l_math_mul},
    {"div", l_math_div},
    {"dot", l_math_dot},
    {"cross", l_math_cross},
    {"length", l_math_length},
    {"normalize", l_math_normalize},
    {"distance", l_math_distance},
    {"transpose", l_math_transpose},
    {"determinant", l_math_determinant},
    {"inverse", l_math_inverse},
    // deprecated 1.x names
    {"vec2", l_math_vec2},
    {"vec3", l_math_vec3},
    {"vec4", l_math_vec4},
    {"vec_add", l_math_add},
    {"vec_sub", l_math_sub},
    {"vec_scale", l_math_vec_scale},
    {"vec_length", l_math_length},
    {"vec_normalize", l_math_normalize},
    {"vec_dot", l_math_dot},
    {NULL, NULL}
};

static const luaL_Reg vec_methods[] = {
    {"dot", l_math_dot},
    {"cross", l_math_cross},
    {"length", l_math_length},
    {"normalize", l_math_normalize},
    {"distance", l_math_distance},
    {"lerp", l_math_lerp},
    {"unpack", l_math_unpack},
    {NULL, NULL}
};

static const luaL_Reg mat_methods[] = {
    {"get", l_math_mat_get},
    {"set", l_math_mat_set},
    {"row", l_math_mat_row},
    {"col", l_math_mat_col},
    {"transpose", l_math_transpose},
    {"determinant", l_math_determinant},
    {"inverse", l_math_inverse},
    {"unpack", l_math_unpack},
    {NULL, NULL}
};

static const luaL_Reg arith_meta[] = {
    {"__add", l_math_add},
    {"__sub", l_math_sub},
    {"__mul", l_math_mul},
    {"__div", l_math_div},
    {"__unm", l_math_unm},
    {"__eq", l_math_eq},
    {NULL, NULL}
};

static void register_metatables(lua_State* L) {
    // Vec: __index is a function (for .x/.y/.z/.w); the methods table is
    // also kept as __methods so tools can list it.
    luaL_newmetatable(L, VEC_METATABLE);
    luaL_setfuncs(L, arith_meta, 0);
    lua_pushcfunction(L, l_vec_tostring);
    lua_setfield(L, -2, "__tostring");
    lua_pushcfunction(L, l_vec_newindex);
    lua_setfield(L, -2, "__newindex");
    lua_newtable(L);
    luaL_setfuncs(L, vec_methods, 0);
    lua_pushvalue(L, -1);
    lua_setfield(L, -3, "__methods");
    lua_pushcclosure(L, l_vec_index, 1);
    lua_setfield(L, -2, "__index");
    lua_pop(L, 1);

    // Mat: rows/cols are raw fields, so __index can be the methods table
    luaL_newmetatable(L, MAT_METATABLE);
    luaL_setfuncs(L, arith_meta, 0);
    lua_pushcfunction(L, l_mat_tostring);
    lua_setfield(L, -2, "__tostring");
    lua_newtable(L);
    luaL_setfuncs(L, mat_methods, 0);
    lua_setfield(L, -2, "__index");
    lua_pop(L, 1);
}

void lua_register_math_api(lua_State* L) {
    register_metatables(L);

    lua_getglobal(L, "PudimBasicsGl");
    if (lua_isnil(L, -1)) {
        lua_pop(L, 1);
        lua_newtable(L);
        lua_setglobal(L, "PudimBasicsGl");
        lua_getglobal(L, "PudimBasicsGl");
    }

    // Create math subtable (PudimBasicsGl.math, separate from standard math)
    lua_newtable(L);
    luaL_setfuncs(L, math_funcs, 0);

    // Add constants
    lua_pushnumber(L, M_PI); lua_setfield(L, -2, "PI");
    lua_pushnumber(L, M_PI * 2); lua_setfield(L, -2, "TAU");
    lua_pushnumber(L, M_PI / 2); lua_setfield(L, -2, "HALF_PI");

    lua_setfield(L, -2, "math");

    lua_pop(L, 1);
}
