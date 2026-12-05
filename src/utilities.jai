#load "color.jai";
#load "ray.jai";
#load "interval.jai";

Point3 :: Vector3;

degrees_to_radians :: (
    degrees: float32
) -> float32 {
    return degrees * PI / 180.0;
}
