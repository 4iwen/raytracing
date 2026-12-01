#import "Math";

Color :: Vector3;

write_color :: (pixel_color: Color) {
    r := pixel_color.x;
    g := pixel_color.y;
    b := pixel_color.z;

    r_byte := cast(s64) (255.999 * r);
    g_byte := cast(s64) (255.999 * g);
    b_byte := cast(s64) (255.999 * b);

    print("% % %\n", r_byte, g_byte, b_byte);
}
