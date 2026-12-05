Sphere :: struct {
    using #as base: Hittable;
    base.type = Sphere;

    center:    Point3;
    radius:    float32;
    material: *Material;
}

make_sphere :: (
    center:    Point3,
    radius:    float32,
    material: *Material
) -> Sphere {
    sphere: Sphere;
    sphere.center   = center;
    sphere.radius   = max(0.0, radius);
    sphere.material = material;
    return sphere;
}

sphere_hit :: (
    sphere: *Sphere,
    ray:     Ray,
    ray_t:   Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    ray_to_center:            Vector3 = sphere.center - ray.origin;
    direction_length_squared: float32 = length_squared(ray.direction);
    half_b:                   float32 = dot(ray.direction, ray_to_center);
    constant_term:            float32 = length_squared(ray_to_center) - square(sphere.radius);
    discriminant:             float32 = half_b * half_b - direction_length_squared * constant_term;
    if discriminant < 0 {
        return false, record;
    }

    sqrt_discriminant: float32 = sqrt(discriminant);

    // Find the nearest root that lies in the acceptable range.
    root := (half_b - sqrt_discriminant) / direction_length_squared;
    if !interval_surrounds(ray_t, root) {
        root = (half_b + sqrt_discriminant) / direction_length_squared;
        if !interval_surrounds(ray_t, root) {
            return false, record;
        }
    }

    record.t                = root;
    record.position         = ray_at(ray, record.t);
    outward_normal: Vector3 = (record.position - sphere.center) / sphere.radius;
    set_face_normal(*record, ray, outward_normal);
    record.material         = sphere.material;

    return true, record;
}
