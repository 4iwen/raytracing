#load "motion.jai";

Sphere :: struct {
    using #as base: Hittable;
    base.type = Sphere;

    center_motion: Linear_Motion;
    radius:        float32;
    material:     *Material;
}

// Stationary sphere.
make_sphere :: (
    static_center: Point3,
    radius:        float32,
    material:     *Material
) -> Sphere {
    sphere: Sphere;
    sphere.center_motion = Linear_Motion.{static_center, Vector3.{0, 0, 0}};
    sphere.radius        = max(0.0, radius);
    sphere.material      = material;

    radius_vector: Vector3 = .{sphere.radius, sphere.radius, sphere.radius};
    sphere.bounding_box    = make_aabb(static_center - radius_vector, static_center + radius_vector);
    return sphere;
}

// Moving sphere.
make_sphere :: (
    center_start: Point3,
    center_end:   Point3,
    radius:       float32,
    material:    *Material
) -> Sphere {
    sphere: Sphere;
    sphere.center_motion = Linear_Motion.{center_start, center_end - center_start};
    sphere.radius        = max(0.0, radius);
    sphere.material      = material;

    // Bounds of the whole range of motion, from time 0 to time 1.
    radius_vector:  Vector3 = .{sphere.radius, sphere.radius, sphere.radius};
    center_at_start: Point3 = linear_motion_at(sphere.center_motion, 0);
    center_at_end:   Point3 = linear_motion_at(sphere.center_motion, 1);
    box_at_start:      AABB = make_aabb(center_at_start - radius_vector, center_at_start + radius_vector);
    box_at_end:        AABB = make_aabb(center_at_end - radius_vector, center_at_end + radius_vector);
    sphere.bounding_box     = make_aabb(box_at_start, box_at_end);
    return sphere;
}

sphere_hit :: (
    sphere: *Sphere,
    ray:     Ray,
    ray_t:   Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    current_center:           Point3  = linear_motion_at(sphere.center_motion, ray.time);
    ray_to_center:            Vector3 = current_center - ray.origin;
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
    outward_normal: Vector3 = (record.position - current_center) / sphere.radius;
    set_face_normal(*record, ray, outward_normal);
    record.material         = sphere.material;

    return true, record;
}
