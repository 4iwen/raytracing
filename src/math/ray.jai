#import "Math";

Ray :: struct {
    origin:    Point3;
    direction: Vector3;
    time:      float32;
}

make_ray :: (
    origin:    Point3,
    direction: Vector3,
    time:      float32 = 0
) -> Ray {
    ray: Ray;
    ray.origin    = origin;
    ray.direction = direction;
    ray.time      = time;
    return ray;
}

ray_at :: (
    ray: Ray,
    t:   float32
) -> Point3 {
    return ray.origin + t * ray.direction;
}
