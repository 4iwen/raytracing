#import "Basic";

main :: () {
    image_width:  s64 = 256;
    image_height: s64 = 256;

    print("P3\n% %\n255\n", image_width, image_height);
    for j: 0..image_height - 1 {
        for i: 0..image_width - 1 {
            r: float64 = cast(float64) i / (image_width - 1); 
            g: float64 = cast(float64) j / (image_height - 1); 
            b: float64 = 0.0;

            ir: s64 = cast(s64) (255.999 * r);
            ig: s64 = cast(s64) (255.999 * g);
            ib: s64 = cast(s64) (255.999 * b);
            
            print("% % %\n", ir, ig, ib);
        }
    }
}
