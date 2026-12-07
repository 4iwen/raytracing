#import "Random";

Perlin_Noise :: struct {
    POINT_COUNT: s64 : 256;

    random_vector: [POINT_COUNT] Vector3;
    permutation_x: [POINT_COUNT] s64;
    permutation_y: [POINT_COUNT] s64;
    permutation_z: [POINT_COUNT] s64;
}

make_perlin_noise :: () -> Perlin_Noise {
    perlin_noise: Perlin_Noise;

    for i: 0..perlin_noise.POINT_COUNT - 1 {
        perlin_noise.random_vector[i] = normalize(random_vector3_within_range(-1, 1));
    }

    generate_permutation(perlin_noise.permutation_x);
    generate_permutation(perlin_noise.permutation_y);
    generate_permutation(perlin_noise.permutation_z);

    return perlin_noise;
}

perlin_noise_get_noise :: (
    perlin_noise: *Perlin_Noise,
    position:      Point3
) -> float32 {
    using perlin_noise;

    u: float32 = frac(position.x);
    v: float32 = frac(position.y);
    w: float32 = frac(position.z);

    i: s64 = cast(s64) floor(position.x);
    j: s64 = cast(s64) floor(position.y);
    k: s64 = cast(s64) floor(position.z);

    corners: [2][2][2] Vector3;
    for di: 0..1 {
        for dj: 0..1 {
            for dk: 0..1 {
                corners[di][dj][dk] = random_vector[
                    permutation_x[(i + di) & 255] ^
                    permutation_y[(j + dj) & 255] ^
                    permutation_z[(k + dk) & 255]
                ];
            }
        }
    }

    return perlin_interpolation(corners, u, v, w);
}

perlin_noise_get_turbulence :: (
    perlin_noise: *Perlin_Noise,
    position:      Point3,
    depth:         s64
) -> float32 {
    accumulator:   float32 = 0;
    temp_position:  Point3 = position;
    weight:        float32 = 1.0;

    for 0..depth - 1 {
        accumulator   += weight * perlin_noise_get_noise(perlin_noise, temp_position);
        weight        *= 0.5;
        temp_position *= 2;
    }

    return abs(accumulator);
}

#scope_file

generate_permutation :: (permutation: [] s64) {
    for i: 0..permutation.count - 1 {
        permutation[i] = i;
    }

    permute(permutation);
}

permute :: (permutation: [] s64) {
    for < i: 1..permutation.count - 1 {
        target:         s64 = cast(s64) (random_get_zero_to_one_open() * (i + 1));
        tmp:            s64 = permutation[i];
        permutation[i]      = permutation[target];
        permutation[target] = tmp;
    }
}

trilinear_interpolation :: (
    corners: [2][2][2] float32,
    u:                 float32,
    v:                 float32,
    w:                 float32
) -> float32 {
    edge_00: float32 = lerp(corners[0][0][0], corners[1][0][0], u);
    edge_10: float32 = lerp(corners[0][1][0], corners[1][1][0], u);
    edge_01: float32 = lerp(corners[0][0][1], corners[1][0][1], u);
    edge_11: float32 = lerp(corners[0][1][1], corners[1][1][1], u);

    face_0: float32 = lerp(edge_00, edge_10, v);
    face_1: float32 = lerp(edge_01, edge_11, v);

    return lerp(face_0, face_1, w);
}

perlin_interpolation :: (
    corners: [2][2][2] Vector3,
    u:                 float32,
    v:                 float32,
    w:                 float32
) -> float32 {
    uu: float32 = u * u * (3 - 2 * u);
    vv: float32 = v * v * (3 - 2 * v);
    ww: float32 = w * w * (3 - 2 * w);
    accumulator: float32 = 0;
    
    for i: 0..1 {
        for j: 0..1 {
            for k: 0..1 {
                weight_vector: Vector3 = .{u - i, v - j, w - k};
                accumulator += (i * uu + (1 - i) * (1 - uu)) *
                               (j * vv + (1 - j) * (1 - vv)) *
                               (k * ww + (1 - k) * (1 - ww)) *
                               dot(corners[i][j][k], weight_vector);
            }
        }
    }

    return accumulator;
}
