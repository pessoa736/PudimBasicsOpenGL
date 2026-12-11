-- pb.math: vectors and small math helpers. See api/README.md.
return {
    name = "math",
    summary = "Vector math and utility functions",
    aliases = {
        {
            name = "Vec",
            type = "Vec2|Vec3|Vec4",
        },
    },
    classes = {
        {
            name = "Vec2",
            doc = "A 2D vector table.",
            fields = {
                { "x", "number", "X component" },
                { "y", "number", "Y component" },
            },
        },
        {
            name = "Vec3",
            doc = "A 3D vector table.",
            fields = {
                { "x", "number", "X component" },
                { "y", "number", "Y component" },
                { "z", "number", "Z component" },
            },
        },
        {
            name = "Vec4",
            doc = "A 4D vector table.",
            fields = {
                { "x", "number", "X component" },
                { "y", "number", "Y component" },
                { "z", "number", "Z component" },
                { "w", "number", "W component" },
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
            summary = "Linear interpolation",
            summary_pt = "Interpolação linear",
            doc = "**Linear interpolation** between two values.",
            params = {
                { "a", "number", "Start value" },
                { "b", "number", "End value" },
                { "t", "number", "Interpolation factor (`0.0` = a, `1.0` = b)" },
            },
            returns = {
                { "number", "result", "Interpolated value" },
            },
            example = "local mid = pb.math.lerp(0, 100, 0.5)  -- 50",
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
            name = "vec2",
            summary = "Create a 2D vector `{x, y}`",
            summary_pt = "Cria um vetor 2D `{x, y}`",
            doc = "Create a **2D vector** table `{x, y}`.",
            params = {
                { "x?", "number", "X component (default `0`)" },
                { "y?", "number", "Y component (default `0`)" },
            },
            returns = {
                { "Vec2", "vec", "The vector table" },
            },
            example = [[
local pos = pb.math.vec2(100, 200)
print(pos.x, pos.y)]],
        },
        {
            name = "vec3",
            summary = "Create a 3D vector `{x, y, z}`",
            summary_pt = "Cria um vetor 3D `{x, y, z}`",
            doc = "Create a **3D vector** table `{x, y, z}`.",
            params = {
                { "x?", "number", "X component (default `0`)" },
                { "y?", "number", "Y component (default `0`)" },
                { "z?", "number", "Z component (default `0`)" },
            },
            returns = {
                { "Vec3", "vec", "The vector table" },
            },
        },
        {
            name = "vec4",
            summary = "Create a 4D vector `{x, y, z, w}`",
            summary_pt = "Cria um vetor 4D `{x, y, z, w}`",
            doc = "Create a **4D vector** table `{x, y, z, w}`.",
            params = {
                { "x?", "number", "X component (default `0`)" },
                { "y?", "number", "Y component (default `0`)" },
                { "z?", "number", "Z component (default `0`)" },
                { "w?", "number", "W component (default `0`)" },
            },
            returns = {
                { "Vec4", "vec", "The vector table" },
            },
        },
        {
            name = "vec_add",
            summary = "Add vectors",
            summary_pt = "Soma vetores",
            doc = "**Add** two vectors (works with `Vec2`, `Vec3`, or `Vec4`).",
            params = {
                { "v1", "Vec", "First vector" },
                { "v2", "Vec", "Second vector" },
            },
            returns = {
                { "Vec", "result", "Sum vector (same dimension as inputs)" },
            },
            example = [[
local v = pb.math.vec_add(pb.math.vec2(1, 2), pb.math.vec2(3, 4))
-- v = {x=4, y=6}]],
        },
        {
            name = "vec_sub",
            summary = "Subtract vectors",
            summary_pt = "Subtrai vetores",
            doc = "**Subtract** two vectors (`v1 - v2`).",
            params = {
                { "v1", "Vec", "First vector" },
                { "v2", "Vec", "Second vector" },
            },
            returns = {
                { "Vec", "result", "Difference vector" },
            },
        },
        {
            name = "vec_scale",
            summary = "Scale vector by scalar",
            summary_pt = "Multiplica um vetor por um escalar",
            doc = "**Scale** a vector by a scalar factor.",
            params = {
                { "v", "Vec", "Vector to scale" },
                { "scalar", "number", "Scale factor" },
            },
            returns = {
                { "Vec", "result", "Scaled vector" },
            },
            example = "local doubled = pb.math.vec_scale(velocity, 2.0)",
        },
        {
            name = "vec_length",
            summary = "Calculate vector length",
            summary_pt = "Comprimento do vetor",
            doc = "Get the **length** (magnitude) of a vector.",
            params = {
                { "v", "Vec", "Vector" },
            },
            returns = {
                { "number", "length", "Vector length (Euclidean norm)" },
            },
        },
        {
            name = "vec_normalize",
            summary = "Normalize vector",
            summary_pt = "Normaliza o vetor",
            doc = [[
**Normalize** a vector (make it unit length).

Returns a zero vector if the input length is `~0`.]],
            params = {
                { "v", "Vec", "Vector to normalize" },
            },
            returns = {
                { "Vec", "result", "Normalized vector" },
            },
        },
        {
            name = "vec_dot",
            summary = "Dot product of vectors",
            summary_pt = "Produto escalar",
            doc = "Compute the **dot product** of two vectors.",
            params = {
                { "v1", "Vec", "First vector" },
                { "v2", "Vec", "Second vector" },
            },
            returns = {
                { "number", "result", "Dot product" },
            },
        },
    },
}
