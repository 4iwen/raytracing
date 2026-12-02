#import "Math";

Point3 :: Vector3;

Ray :: struct {
    origin:    Point3;
    direction: Vector3;
};

ray_at :: (ray: Ray, t: float32) -> Point3 {
    return ray.origin + t * ray.direction;
}
