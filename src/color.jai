#import "Math";

Color :: Vector3;

write_color :: (pixel_color: Color) {
    r: float32 = pixel_color.x;
    g: float32 = pixel_color.y;
    b: float32 = pixel_color.z;

    r_byte: s64 = cast(s64) (255.999 * r);
    g_byte: s64 = cast(s64) (255.999 * g);
    b_byte: s64 = cast(s64) (255.999 * b);

    print("% % %\n", r_byte, g_byte, b_byte);
}
