#import "Basic";
#import "Math";

// The running total of all samples taken for every pixel. Divide a pixel by sample_count for its color.
Framebuffer :: struct {
    width:         s64;
    height:        s64;
    sample_count:  s64;
    color_sums: [] Color;
}

make_framebuffer :: (
    width:  s64,
    height: s64
) -> Framebuffer {
    framebuffer: Framebuffer;
    framebuffer.width      = width;
    framebuffer.height     = height;
    framebuffer.color_sums = NewArray(width * height, Color);
    return framebuffer;
}
