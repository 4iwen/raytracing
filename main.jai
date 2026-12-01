#import "Basic";

#load "color.jai";

main :: () {
    image_width:  s64 = 256;
    image_height: s64 = 256;

    print("P3\n% %\n255\n", image_width, image_height);
    for j: 0..image_height - 1 {
        print("\rScanlines remaining: % ", image_height - j, to_standard_error = true);
        for i: 0..image_width - 1 {
            pixel_color := Color.{
                cast(float32) i / (image_width - 1),
                cast(float32) j / (image_height - 1),
                0
            };        
            write_color(pixel_color);
        }
    }
    print("\rDone.                 \n", to_standard_error = true);
}
