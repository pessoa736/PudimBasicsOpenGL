-- pb.math: N-dimensional vectors, NxM matrices and small math helpers. See api/README.md.
return {
    name = "math",
    summary = "Vectors, matrices and utility functions",
    doc = [[
Vectors of any size (`vec`) and matrices of any size (`mat`), with the `+ - * /`
operators between matrices, vectors and numbers.

- A **vector** is a Lua list `{c1, c2, ..., cN}`; `v.x`, `v.y`, `v.z`, `v.w`
  read and write components 1 to 4, and `#v` is its size.
- A **matrix** is **one flat list** of `rows * cols` numbers in row-major order
  (element `(i, j)` is `m[(i - 1) * m.cols + j]`), with the fields `rows` and `cols`.

| Expression | Result |
|---|---|
| `a + b`, `a - b` | element by element (same size), or every element with a number |
| `vec * vec`, `vec / vec` | element by element |
| `mat * mat` | matrix product (`a.cols == b.rows`) |
| `mat * vec` | the vector as a column: vector of `mat.rows` components |
| `vec * mat` | the vector as a row: vector of `mat.cols` components |
| `x * n`, `n * x`, `x / n` | every element times / divided by the number |
| `-x` | every element negated |
| `a == b` | same kind, same size, same elements |

The functions `add`, `sub`, `mul` and `div` do the same as the operators and
also accept plain lists (`{1, 2}`) and `{x=, y=}` tables as vectors.]],
    aliases = {
        {
            name = "VecLike",
            type = "Vec|number[]|{x: number, y: number, z?: number, w?: number}",
            doc = "A vector, a plain list of numbers or a table with `x`, `y` (and `z`, `w`).",
        },
        {
            name = "MathValue",
            type = "number|Vec|Mat",
            doc = "A number, a vector or a matrix.",
        },
    },
    classes = {
        {
            name = "Vec",
            metatable = "PudimBasicsGl.Vec",
            instance = "v",
            doc = [[
A vector of N components: a Lua list `{c1, ..., cN}` with a metatable.
`v.x`, `v.y`, `v.z`, `v.w` are components 1 to 4; `#v` is the size.]],
            example = [[
local v = pb.math.vec(1, 2, 3)
print(v.x, v[3], #v)          -- 1.0  3.0  3
local w = (v + pb.math.vec(1, 1, 1)) * 2
print(w)                      -- Vec(4, 6, 8)]],
            fields = {
                { "[integer]", "number", "Component i" },
                { "x", "number", "Component 1" },
                { "y", "number", "Component 2" },
                { "z", "number", "Component 3 (nil if the vector has fewer)" },
                { "w", "number", "Component 4 (nil if the vector has fewer)" },
            },
            operators = {
                { "add", "Vec|number", "Vec" },
                { "sub", "Vec|number", "Vec" },
                { "mul", "Mat", "Vec" },
                { "mul", "Vec|number", "Vec" },
                { "div", "Vec|number", "Vec" },
                { "unm", nil, "Vec" },
            },
            methods = {
                {
                    name = "dot",
                    summary = "Dot product",
                    summary_pt = "Produto escalar",
                    doc = "Same as `pb.math.dot(v, other)`.",
                    params = { { "other", "VecLike", "Vector of the same size" } },
                    returns = { { "number", "result", "Dot product" } },
                },
                {
                    name = "cross",
                    summary = "Cross product (2D or 3D)",
                    summary_pt = "Produto vetorial (2D ou 3D)",
                    doc = "Same as `pb.math.cross(v, other)`.",
                    params = { { "other", "VecLike", "Vector of the same size" } },
                    returns = { { "Vec|number", "result", "3D: a vector; 2D: the z of the 3D product" } },
                },
                {
                    name = "length",
                    summary = "Length (Euclidean norm)",
                    summary_pt = "Comprimento (norma euclidiana)",
                    doc = "Same as `pb.math.length(v)`.",
                    returns = { { "number", "length", "Vector length" } },
                },
                {
                    name = "normalize",
                    summary = "Unit vector in the same direction",
                    summary_pt = "Vetor unitário na mesma direção",
                    doc = "Same as `pb.math.normalize(v)`.",
                    returns = { { "Vec", "result", "Normalized vector" } },
                },
                {
                    name = "distance",
                    summary = "Distance to another point",
                    summary_pt = "Distância até outro ponto",
                    doc = "Same as `pb.math.distance(v, other)`.",
                    params = { { "other", "VecLike", "Vector of the same size" } },
                    returns = { { "number", "distance", "Length of `v - other`" } },
                },
                {
                    name = "lerp",
                    summary = "Interpolate towards another vector",
                    summary_pt = "Interpola até outro vetor",
                    doc = "Same as `pb.math.lerp(v, other, t)`.",
                    params = {
                        { "other", "VecLike", "Target vector" },
                        { "t", "number", "Interpolation factor" },
                    },
                    returns = { { "Vec", "result", "Interpolated vector" } },
                },
                {
                    name = "unpack",
                    summary = "Return the components",
                    summary_pt = "Retorna os componentes",
                    doc = "Return every component, in order.",
                    returns = { { "number", "...", "The components" } },
                    example = [[shader:set_vec3("uColor", color:unpack())]],
                },
            },
        },
        {
            name = "Mat",
            metatable = "PudimBasicsGl.Mat",
            instance = "m",
            doc = [[
A matrix of `rows` x `cols`: **one flat Lua list** of `rows * cols` numbers in
row-major order (element `(i, j)` is `m[(i - 1) * m.cols + j]`), plus the
fields `rows` and `cols`.

`shader:set_mat4` expects column-major order: pass `m:transpose()`.]],
            example = [[
local A = pb.math.mat(2, 3, 1, 2, 3,
                            4, 5, 6)
print(A[4], A:get(2, 1))      -- 4.0  4.0
print(A * pb.math.vec(1, 1, 1)) -- Vec(6, 15)]],
            fields = {
                { "[integer]", "number", "Element i of the flat list (row-major)" },
                { "rows", "integer", "Number of rows" },
                { "cols", "integer", "Number of columns" },
            },
            operators = {
                { "add", "Mat|number", "Mat" },
                { "sub", "Mat|number", "Mat" },
                { "mul", "Vec", "Vec" },
                { "mul", "Mat|number", "Mat" },
                { "div", "number", "Mat" },
                { "unm", nil, "Mat" },
            },
            methods = {
                {
                    name = "get",
                    summary = "Element at row i, column j",
                    summary_pt = "Elemento na linha i, coluna j",
                    doc = "Element at row `i`, column `j` (1-based).",
                    params = {
                        { "i", "integer", "Row" },
                        { "j", "integer", "Column" },
                    },
                    returns = { { "number", "value", "The element" } },
                },
                {
                    name = "set",
                    summary = "Set the element at row i, column j",
                    summary_pt = "Altera o elemento na linha i, coluna j",
                    doc = "Set the element at row `i`, column `j` (1-based). Returns the matrix itself.",
                    params = {
                        { "i", "integer", "Row" },
                        { "j", "integer", "Column" },
                        { "value", "number", "New value" },
                    },
                    returns = { { "Mat", "m", "The same matrix" } },
                },
                {
                    name = "row",
                    summary = "Row i as a vector",
                    summary_pt = "Linha i como vetor",
                    doc = "Row `i` as a new vector of `cols` components.",
                    params = { { "i", "integer", "Row" } },
                    returns = { { "Vec", "row", "The row" } },
                },
                {
                    name = "col",
                    summary = "Column j as a vector",
                    summary_pt = "Coluna j como vetor",
                    doc = "Column `j` as a new vector of `rows` components.",
                    params = { { "j", "integer", "Column" } },
                    returns = { { "Vec", "col", "The column" } },
                },
                {
                    name = "transpose",
                    summary = "Transposed matrix",
                    summary_pt = "Matriz transposta",
                    doc = "Same as `pb.math.transpose(m)`.",
                    returns = { { "Mat", "result", "`cols` x `rows` matrix" } },
                },
                {
                    name = "determinant",
                    summary = "Determinant (square matrices)",
                    summary_pt = "Determinante (matrizes quadradas)",
                    doc = "Same as `pb.math.determinant(m)`.",
                    returns = { { "number", "det", "The determinant" } },
                },
                {
                    name = "inverse",
                    summary = "Inverse matrix (square matrices)",
                    summary_pt = "Matriz inversa (matrizes quadradas)",
                    doc = "Same as `pb.math.inverse(m)`.",
                    returns = {
                        { "Mat?", "result", "The inverse, or `nil` if the matrix is singular" },
                        { "string?", "error", "`\"matrix is singular\"`" },
                    },
                },
                {
                    name = "unpack",
                    summary = "Return the elements",
                    summary_pt = "Retorna os elementos",
                    doc = "Return every element of the flat list, in row-major order.",
                    returns = { { "number", "...", "The elements" } },
                },
            },
        },
    },
    constants = {
        { "PI", 3.141592653589793, "π" },
        { "TAU", 6.283185307179586, "2π, a full turn in radians" },
        { "HALF_PI", 1.5707963267948966, "π/2, a quarter turn" },
    },
    functions = {
        {
            name = "lerp",
            summary = "Linear interpolation (numbers, vectors, matrices)",
            summary_pt = "Interpolação linear (números, vetores, matrizes)",
            doc = [[
**Linear interpolation** between two values: `a + (b - a) * t`.

Works with numbers, vectors and matrices (`a` and `b` of the same size).]],
            params = {
                { "a", "MathValue|VecLike", "Start value" },
                { "b", "MathValue|VecLike", "End value" },
                { "t", "number", "Interpolation factor (`0.0` = a, `1.0` = b)" },
            },
            returns = {
                { "MathValue", "result", "Interpolated value" },
            },
            example = [[
local mid = pb.math.lerp(0, 100, 0.5)  -- 50
local p = pb.math.lerp(pb.math.vec(0, 0), pb.math.vec(10, 20), 0.5)  -- Vec(5, 10)]],
        },
        {
            name = "clamp",
            summary = "Clamp value between min and max",
            summary_pt = "Limita um valor entre mínimo e máximo",
            doc = "**Clamp** a value between `min` and `max`.",
            params = {
                { "value", "number", "Value to clamp" },
                { "min", "number", "Minimum bound" },
                { "max", "number", "Maximum bound" },
            },
            returns = {
                { "number", "result", "Clamped value" },
            },
            example = "local hp = pb.math.clamp(hp - damage, 0, max_hp)",
        },
        {
            name = "radians",
            summary = "Convert degrees to radians",
            summary_pt = "Converte graus em radianos",
            doc = "Convert **degrees** to **radians**.",
            params = {
                { "degrees", "number", "Angle in degrees" },
            },
            returns = {
                { "number", "radians", "Angle in radians" },
            },
        },
        {
            name = "degrees",
            summary = "Convert radians to degrees",
            summary_pt = "Converte radianos em graus",
            doc = "Convert **radians** to **degrees**.",
            params = {
                { "radians", "number", "Angle in radians" },
            },
            returns = {
                { "number", "degrees", "Angle in degrees" },
            },
        },
        {
            name = "vec",
            summary = "Create a vector of N components",
            summary_pt = "Cria um vetor de N componentes",
            doc = [[
Create a **vector** of any size: one component per argument, or a copy of a
list (`{1, 2, 3}`), of another vector or of a `{x=, y=, z=, w=}` table.]],
            params = {
                { "...", "number", "The components (at least one)" },
            },
            overloads = { "fun(list: PudimBasicsGl.VecLike): PudimBasicsGl.Vec" },
            returns = {
                { "Vec", "vec", "The vector" },
            },
            example = [[
local pos = pb.math.vec(100, 200)       -- 2D
local color = pb.math.vec(1, 0.5, 0, 1) -- 4D
local big = pb.math.vec({1, 2, 3, 4, 5, 6})
print(pos.x, pos.y, #big)]],
        },
        {
            name = "mat",
            summary = "Create a rows x cols matrix (flat list)",
            summary_pt = "Cria uma matriz linhas x colunas (lista plana)",
            doc = [[
Create a **matrix** of `rows` x `cols`. The values come in row-major order,
either as numbers after `cols` or as one flat list; without values the matrix
is filled with zeros. The matrix is a single flat list, not a list of lists.]],
            params = {
                { "rows", "integer", "Number of rows" },
                { "cols", "integer", "Number of columns" },
                { "...", "number", "`rows * cols` values, row by row (optional: zeros)" },
            },
            overloads = { "fun(rows: integer, cols: integer, values: number[]): PudimBasicsGl.Mat" },
            returns = {
                { "Mat", "mat", "The matrix" },
            },
            example = [[
local A = pb.math.mat(2, 2, 1, 2,
                            3, 4)
local B = pb.math.mat(2, 3, {1, 2, 3, 4, 5, 6})
local Z = pb.math.mat(3, 3)             -- zeros
print(A * B)                            -- Mat2x3(9, 12, 15; 19, 26, 33)]],
        },
        {
            name = "identity",
            summary = "Identity matrix n x n",
            summary_pt = "Matriz identidade n x n",
            doc = "Create the **identity matrix** of `n` x `n`.",
            params = {
                { "n", "integer", "Size" },
            },
            returns = {
                { "Mat", "mat", "The identity matrix" },
            },
        },
        {
            name = "add",
            summary = "a + b (numbers, vectors, matrices)",
            summary_pt = "a + b (números, vetores, matrizes)",
            doc = [[
**Add** element by element: two vectors (same size), two matrices (same size),
or a vector/matrix and a number (added to every element). Same as `a + b`.]],
            params = {
                { "a", "MathValue|VecLike", "First operand" },
                { "b", "MathValue|VecLike", "Second operand" },
            },
            returns = {
                { "MathValue", "result", "Sum" },
            },
            example = [[
local v = pb.math.add({1, 2}, {3, 4})  -- Vec(4, 6)]],
        },
        {
            name = "sub",
            summary = "a - b (numbers, vectors, matrices)",
            summary_pt = "a - b (números, vetores, matrizes)",
            doc = "**Subtract** element by element, with the same rules as `add`. Same as `a - b`.",
            params = {
                { "a", "MathValue|VecLike", "First operand" },
                { "b", "MathValue|VecLike", "Second operand" },
            },
            returns = {
                { "MathValue", "result", "Difference" },
            },
        },
        {
            name = "mul",
            summary = "a * b (matrix product, matrix x vector, scale)",
            summary_pt = "a * b (produto de matrizes, matriz x vetor, escala)",
            doc = [[
**Multiply**. Same as `a * b`:

- matrix x matrix: matrix product (`a.cols == b.rows`)
- matrix x vector: the vector is a column; returns a vector of `a.rows` components
- vector x matrix: the vector is a row; returns a vector of `b.cols` components
- with a number: every element times the number
- vector x vector: element by element]],
            params = {
                { "a", "MathValue|VecLike", "First operand" },
                { "b", "MathValue|VecLike", "Second operand" },
            },
            returns = {
                { "MathValue", "result", "Product" },
            },
            example = [[
local R = pb.math.mat(2, 2, 0, -1,
                            1,  0)        -- 90° rotation
local p = R * pb.math.vec(1, 0)          -- Vec(0, 1)
local doubled = pb.math.mul(velocity, 2)]],
        },
        {
            name = "div",
            summary = "a / b (element by element)",
            summary_pt = "a / b (elemento a elemento)",
            doc = [[
**Divide** element by element, with the same rules as `add`. Same as `a / b`.
To "divide" by a matrix, multiply by its `inverse`.]],
            params = {
                { "a", "MathValue|VecLike", "First operand" },
                { "b", "MathValue|VecLike", "Second operand" },
            },
            returns = {
                { "MathValue", "result", "Quotient" },
            },
        },
        {
            name = "dot",
            summary = "Dot product of vectors",
            summary_pt = "Produto escalar",
            doc = "Compute the **dot product** of two vectors of the same size.",
            params = {
                { "a", "VecLike", "First vector" },
                { "b", "VecLike", "Second vector" },
            },
            returns = {
                { "number", "result", "Dot product" },
            },
        },
        {
            name = "cross",
            summary = "Cross product (3D, or 2D as a number)",
            summary_pt = "Produto vetorial (3D, ou 2D como número)",
            doc = [[
**Cross product**. For 3D vectors returns a vector; for 2D vectors returns the
`z` of the 3D product (`a.x * b.y - a.y * b.x`), handy to know which side a
point is on.]],
            params = {
                { "a", "VecLike", "First vector" },
                { "b", "VecLike", "Second vector" },
            },
            returns = {
                { "Vec|number", "result", "Cross product" },
            },
        },
        {
            name = "length",
            summary = "Vector length",
            summary_pt = "Comprimento do vetor",
            doc = "Get the **length** (Euclidean norm) of a vector.",
            params = {
                { "v", "VecLike", "Vector" },
            },
            returns = {
                { "number", "length", "Vector length" },
            },
        },
        {
            name = "normalize",
            summary = "Normalize vector",
            summary_pt = "Normaliza o vetor",
            doc = [[
**Normalize** a vector (make it unit length).

Returns a zero vector if the input length is `~0`.]],
            params = {
                { "v", "VecLike", "Vector to normalize" },
            },
            returns = {
                { "Vec", "result", "Normalized vector" },
            },
        },
        {
            name = "distance",
            summary = "Distance between two points",
            summary_pt = "Distância entre dois pontos",
            doc = "**Distance** between two vectors of the same size (`length(a - b)`).",
            params = {
                { "a", "VecLike", "First point" },
                { "b", "VecLike", "Second point" },
            },
            returns = {
                { "number", "distance", "Distance" },
            },
        },
        {
            name = "transpose",
            summary = "Transposed matrix",
            summary_pt = "Matriz transposta",
            doc = "**Transpose** a matrix: `rows` x `cols` becomes `cols` x `rows`.",
            params = {
                { "m", "Mat", "Matrix" },
            },
            returns = {
                { "Mat", "result", "Transposed matrix" },
            },
        },
        {
            name = "determinant",
            summary = "Determinant of a square matrix",
            summary_pt = "Determinante de uma matriz quadrada",
            doc = "**Determinant** of a square matrix of any size.",
            params = {
                { "m", "Mat", "Square matrix" },
            },
            returns = {
                { "number", "det", "The determinant" },
            },
        },
        {
            name = "inverse",
            summary = "Inverse of a square matrix",
            summary_pt = "Inversa de uma matriz quadrada",
            doc = "**Inverse** of a square matrix of any size. Returns `nil, \"matrix is singular\"` when there is none.",
            params = {
                { "m", "Mat", "Square matrix" },
            },
            returns = {
                { "Mat?", "result", "The inverse" },
                { "string?", "error", "Error message if the matrix is singular" },
            },
            example = [[
local inv, err = pb.math.inverse(M)
if inv then print(M * inv) end  -- identity]],
        },
        -- Deprecated 1.x names: thin wrappers, removed in 2.0
        {
            name = "vec2",
            summary = "Create a 2D vector (deprecated)",
            summary_pt = "Cria um vetor 2D (obsoleto)",
            deprecated = "Use `pb.math.vec(x, y)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y)`.",
            params = {
                { "x?", "number", "X component (default `0`)" },
                { "y?", "number", "Y component (default `0`)" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec3",
            summary = "Create a 3D vector (deprecated)",
            summary_pt = "Cria um vetor 3D (obsoleto)",
            deprecated = "Use `pb.math.vec(x, y, z)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y, z)`.",
            params = {
                { "x?", "number", "X component (default `0`)" },
                { "y?", "number", "Y component (default `0`)" },
                { "z?", "number", "Z component (default `0`)" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec4",
            summary = "Create a 4D vector (deprecated)",
            summary_pt = "Cria um vetor 4D (obsoleto)",
            deprecated = "Use `pb.math.vec(x, y, z, w)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.vec(x, y, z, w)`.",
            params = {
                { "x?", "number", "X component (default `0`)" },
                { "y?", "number", "Y component (default `0`)" },
                { "z?", "number", "Z component (default `0`)" },
                { "w?", "number", "W component (default `0`)" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec_add",
            summary = "Add vectors (deprecated)",
            summary_pt = "Soma vetores (obsoleto)",
            deprecated = "Use `a + b` or `pb.math.add(a, b)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `a + b` or `pb.math.add(a, b)`.",
            params = {
                { "v1", "VecLike", "First vector" },
                { "v2", "VecLike", "Second vector" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec_sub",
            summary = "Subtract vectors (deprecated)",
            summary_pt = "Subtrai vetores (obsoleto)",
            deprecated = "Use `a - b` or `pb.math.sub(a, b)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `a - b` or `pb.math.sub(a, b)`.",
            params = {
                { "v1", "VecLike", "First vector" },
                { "v2", "VecLike", "Second vector" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec_scale",
            summary = "Scale a vector (deprecated)",
            summary_pt = "Multiplica um vetor por um escalar (obsoleto)",
            deprecated = "Use `v * scalar` or `pb.math.mul(v, scalar)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `v * scalar` or `pb.math.mul(v, scalar)`.",
            params = {
                { "v", "VecLike", "Vector" },
                { "scalar", "number", "Scale factor" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec_length",
            summary = "Vector length (deprecated)",
            summary_pt = "Comprimento do vetor (obsoleto)",
            deprecated = "Use `pb.math.length(v)` or `v:length()`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.length(v)` or `v:length()`.",
            params = {
                { "v", "VecLike", "Vector" },
            },
            returns = { { "number", "result" } },
        },
        {
            name = "vec_normalize",
            summary = "Normalize a vector (deprecated)",
            summary_pt = "Normaliza o vetor (obsoleto)",
            deprecated = "Use `pb.math.normalize(v)` or `v:normalize()`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.normalize(v)` or `v:normalize()`.",
            params = {
                { "v", "VecLike", "Vector" },
            },
            returns = { { "Vec", "result" } },
        },
        {
            name = "vec_dot",
            summary = "Dot product (deprecated)",
            summary_pt = "Produto escalar (obsoleto)",
            deprecated = "Use `pb.math.dot(a, b)` or `a:dot(b)`.",
            doc = "Kept for compatibility with 1.3 and earlier; removed in 2.0. Use `pb.math.dot(a, b)` or `a:dot(b)`.",
            params = {
                { "v1", "VecLike", "First vector" },
                { "v2", "VecLike", "Second vector" },
            },
            returns = { { "number", "result" } },
        },
    },
}
