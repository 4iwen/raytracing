#import "Basic";
#import "Math";
#import "Random";

#load "color.jai";
#load "ray.jai";
#load "interval.jai";

Point3 :: Vector3;

degrees_to_radians :: (
    degrees: float32
) -> float32 {
    return degrees * PI / 180.0;
}

// Returns a random vector with every component in [0, 1).
random_vector3_zero_to_one_open :: () -> Vector3 {
    return Vector3.{
        random_get_zero_to_one_open(),
        random_get_zero_to_one_open(),
        random_get_zero_to_one_open()
    };
}

// Returns a random vector with every component in [minimum, maximum].
random_vector3_within_range :: (
    minimum: float32,
    maximum: float32
) -> Vector3 {
    return Vector3.{
        random_get_within_range(minimum, maximum),
        random_get_within_range(minimum, maximum),
        random_get_within_range(minimum, maximum)
    };
}

// Returns a random vector of length 1, uniformly distributed over the sphere.
random_vector3_unit :: () -> Vector3 {
    while true {
        point:          Vector3 = random_vector3_within_range(-1, 1);
        squared_length: float32 = length_squared(point);
        if 1.0e-30 < squared_length && squared_length <= 1 {
            return point / sqrt(squared_length);
        }
    }

    return Vector3.{0, 0, 0};
}

// Returns a random unit vector that lies in the same hemisphere as the normal.
random_vector3_on_hemisphere :: (normal: Vector3) -> Vector3 {
    on_unit_sphere: Vector3 = random_vector3_unit();
    // In the same hemisphere as the normal
    if dot(on_unit_sphere, normal) > 0 {
        return on_unit_sphere;
    }

    return -on_unit_sphere;
}

random_vector3_in_unit_disk :: () -> Vector3 {
    while true {
        point: Vector3 = .{random_get_within_range(-1, 1), random_get_within_range(-1, 1), 0};
        if length_squared(point) < 1 then return point;
    }

    return Vector3.{0, 0, 0};
}

// Returns true if the vector is close to zero in all dimensions.
vector3_near_zero :: (vector: Vector3) -> bool {
    threshold: float32 = 1.0e-8;
    return abs(vector.x) < threshold && abs(vector.y) < threshold && abs(vector.z) < threshold;
}

// Reflects the vector across a surface with the given unit normal.
reflect :: (
    vector: Vector3,
    normal: Vector3
) -> Vector3 {
    return vector - 2 * dot(vector, normal) * normal;
}

// Refracts a unit vector through a surface with the given unit normal.
// refraction_ratio is the index of the incident side over the index of the transmitted side.
refract :: (
    unit_direction:   Vector3,
    normal:           Vector3,
    refraction_ratio: float32
) -> Vector3 {
    cos_theta:             float32 = min(dot(-unit_direction, normal), 1.0);
    ray_out_perpendicular: Vector3 = refraction_ratio * (unit_direction + cos_theta * normal);
    ray_out_parallel:      Vector3 = -sqrt(abs(1.0 - length_squared(ray_out_perpendicular))) * normal;
    return ray_out_perpendicular + ray_out_parallel;
}
