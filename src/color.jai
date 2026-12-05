#import "Math";

Color :: Vector3;

write_color :: (pixel_color: Color) {
    r: float32 = pixel_color.x;
    g: float32 = pixel_color.y;
    b: float32 = pixel_color.z;

    // Translate the [0, 1] component values to the byte range [0, 255].
    intensity: Interval = .{0, 0.999};
    r_byte: s64 = cast(s64) (256 * interval_clamp(intensity, r));
    g_byte: s64 = cast(s64) (256 * interval_clamp(intensity, g));
    b_byte: s64 = cast(s64) (256 * interval_clamp(intensity, b));

    // Write out the pixel color components.
    print("% % %\n", r_byte, g_byte, b_byte);
}
