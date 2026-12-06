#import "Math";

Color :: Vector3;

write_color :: (pixel_color: Color) {
    r: float32 = pixel_color.x;
    g: float32 = pixel_color.y;
    b: float32 = pixel_color.z;

    // Apply a linear to gamma transform for gamma 2
    r = linear_to_gamma(r);
    g = linear_to_gamma(g);
    b = linear_to_gamma(b);

    // Translate the [0, 1] component values to the byte range [0, 255].
    intensity: Interval = make_interval(0, 0.999);
    r_byte:         s64 = cast(s64) (256 * interval_clamp(intensity, r));
    g_byte:         s64 = cast(s64) (256 * interval_clamp(intensity, g));
    b_byte:         s64 = cast(s64) (256 * interval_clamp(intensity, b));

    // Write out the pixel color components.
    print("% % %\n", r_byte, g_byte, b_byte);
}

linear_to_gamma :: (
    linear_component: float32
) -> float32 {
    if linear_component > 0 {
        return sqrt(linear_component);
    }

    return 0;
}
