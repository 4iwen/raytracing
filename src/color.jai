#import "Basic";
#import "Math";

Color :: Vector3;

// Converts a linear color to gamma corrected byte values in the range [0, 255].
color_to_bytes :: (pixel_color: Color) -> s64, s64, s64 {
    red:   float32 = pixel_color.x;
    green: float32 = pixel_color.y;
    blue:  float32 = pixel_color.z;

    // Apply a linear to gamma transform for gamma 2
    red   = linear_to_gamma(red);
    green = linear_to_gamma(green);
    blue  = linear_to_gamma(blue);

    // Translate the [0, 1] component values to the byte range [0, 255].
    intensity: Interval = make_interval(0, 0.999);
    red_byte:       s64 = cast(s64) (256 * interval_clamp(intensity, red));
    green_byte:     s64 = cast(s64) (256 * interval_clamp(intensity, green));
    blue_byte:      s64 = cast(s64) (256 * interval_clamp(intensity, blue));

    return red_byte, green_byte, blue_byte;
}

#scope_file

linear_to_gamma :: (
    linear_component: float32
) -> float32 {
    if linear_component > 0 {
        return sqrt(linear_component);
    }

    return 0;
}
