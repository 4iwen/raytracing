#import "Basic";
#import "stb_image";

// Image data loaded from a file.
Image :: struct {
    pixels: [] float32; // Linear (gamma = 1) pixel data, empty if nothing was loaded
    width:     s64;     // Loaded image width, 0 if nothing was loaded
    height:    s64;     // Loaded image height, 0 if nothing was loaded
}

// Loads the linear (gamma = 1) image data from the given file name. The pixel data contains the
// three [0.0, 1.0] floating-point values for the first pixel (red, then green, then blue). Pixels
// are contiguous, going left to right for the width of the image, followed by the next row below,
// for the full height of the image. Asserts if the image could not be loaded.
make_image :: (
    filename: string
) -> Image {
    image: Image;

    loaded_width:       s32;
    loaded_height:      s32;
    components_in_file: s32; // Original components per pixel, not needed

    stb_pixels := stbi_loadf(temp_c_string(filename), *loaded_width, *loaded_height, *components_in_file, IMAGE_COMPONENTS_PER_PIXEL);
    assert(stb_pixels != null, "make_image: Could not load image file '%': %", filename, to_string(stbi_failure_reason()));

    image.width  = loaded_width;
    image.height = loaded_height;

    pixel_count: s64 = image.width * image.height * IMAGE_COMPONENTS_PER_PIXEL;
    image.pixels     = NewArray(pixel_count, float32);
    memcpy(image.pixels.data, stb_pixels, pixel_count * size_of(float32));
    stbi_image_free(stb_pixels);

    return image;
}

// Frees the pixel data and leaves the image empty.
image_free :: (
    image: *Image
) {
    free(image.pixels.data);
    image.* = .{};
}

// Returns the color of the pixel at x, y, clamped to the image edges.
image_get_pixel :: (
    image:       *Image,
    pixel_column: s64,
    pixel_row:    s64
) -> Color {
    column: s64 = clamp(pixel_column, 0, image.width - 1);
    row:    s64 = clamp(pixel_row, 0, image.height - 1);

    first_component: s64 = (row * image.width + column) * IMAGE_COMPONENTS_PER_PIXEL;
    return Color.{
        image.pixels[first_component],
        image.pixels[first_component + 1],
        image.pixels[first_component + 2]
    };
}

#scope_file

// Number of color components per pixel: red, green and blue.
IMAGE_COMPONENTS_PER_PIXEL :: 3;
