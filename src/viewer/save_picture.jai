#import "Basic";
#import "String";
#import "System";
#import "stb_image_write";

// Writes the finished image as a PNG next to the executable and returns its file name.
save_picture :: (
    viewer: *Viewer,
    bitmap: *Simp.Bitmap
) -> string {
    width:  s32 = bitmap.width;
    height: s32 = bitmap.height;

    rgb_bytes := NewArray(width * height * 3, u8);
    for pixel: 0..width * height - 1 {
        rgb_bytes[pixel * 3 + 0] = bitmap.data[pixel * 4 + 2];
        rgb_bytes[pixel * 3 + 1] = bitmap.data[pixel * 4 + 1];
        rgb_bytes[pixel * 3 + 2] = bitmap.data[pixel * 4 + 0];
    }

    file_name := tprint("raytracing_%_samples.png", viewer.framebuffer.sample_count);
    file_path := tprint("%%", path_strip_filename(get_path_of_running_executable()), file_name);
    stbi_write_png(temp_c_string(file_path), width, height, 3, rgb_bytes.data, width * 3);
    print("Saved %\n", file_path);

    return copy_string(file_name);
}
