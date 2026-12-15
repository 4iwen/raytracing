#import "Basic";
#import "Math";
#import "Thread";
Simp  :: #import "Simp";
Input :: #import "Input";
#import "Window_Creation";

run_viewer :: (
    camera: *Camera,
    world:  *Hittable
) {
    viewer: Viewer;
    viewer.camera      = camera;
    viewer.world       = world;
    viewer.framebuffer = make_framebuffer(camera.image_width, camera.image_height);
    Simp.bitmap_alloc(*viewer.bitmap, cast(s32) camera.image_width, cast(s32) camera.image_height, .BGRA8);
    init(*viewer.bitmap_lock);

    window_width:   s32 = cast(s32) camera.image_width;
    window_height:  s32 = cast(s32) camera.image_height;
    window: Window_Type = create_window(window_width, window_height, "Raytracing");
    Simp.prepare_window(window, 0);
    window_width, window_height = Simp.get_render_dimensions(window);
    Simp.set_render_target(window, .LEFT_HANDED);

    render_thread: Thread;
    thread_init(*render_thread, render_thread_proc);
    render_thread.data = *viewer;
    thread_start(*render_thread);

    image_texture:      Simp.Texture;
    has_loaded_picture: bool;

    quit := false;
    while !quit {
        Input.update_window_events();

        for Input.get_window_resizes() {
            Simp.update_window(it.window);
            if it.window == window {
                window_width  = it.width;
                window_height = it.height;
            }
        }

        for Input.events_this_frame {
            if it.type == .QUIT then quit = true;
            if it.type == .KEYBOARD && it.key_pressed && it.key_code == .ESCAPE then quit = true;
        }

        // Copy the latest picture to the graphics card.
        lock(*viewer.bitmap_lock);
        if viewer.has_picture {
            Simp.texture_load_from_bitmap(*image_texture, *viewer.bitmap);
            has_loaded_picture = true;
        }
        unlock(*viewer.bitmap_lock);

        Simp.clear_render_target(0.1, 0.1, 0.1, 1);
        if has_loaded_picture {
            Simp.set_shader_for_images(*image_texture);
            Simp.immediate_begin();
            Simp.immediate_quad(
                .{0, 0},
                .{cast(float32) window_width, 0},
                .{cast(float32) window_width, cast(float32) window_height},
                .{0, cast(float32) window_height}
            );
        }
        Simp.immediate_flush();
        Simp.swap_buffers(window);

        sleep_milliseconds(10);
        reset_temporary_storage();
    }

    // Let the render thread finish its current pass before the buffers it uses go away.
    viewer.should_stop = true;
    thread_is_done(*render_thread, -1);
    thread_deinit(*render_thread);
}

#scope_file

Viewer :: struct {
    camera:     *Camera;
    world:      *Hittable;
    framebuffer: Framebuffer;
    bitmap:      Simp.Bitmap; // What the window shows, converted from the framebuffer after every pass
    bitmap_lock: Mutex;       // Guards bitmap and has_picture
    has_picture: bool;
    should_stop: bool;
}

render_thread_proc :: (
    thread: *Thread
) -> s64 {
    viewer := cast(*Viewer) thread.data;

    while !viewer.should_stop && viewer.framebuffer.sample_count < viewer.camera.samples_per_pixel {
        camera_render_pass(viewer.camera, viewer.world, *viewer.framebuffer);

        lock(*viewer.bitmap_lock);
        update_bitmap(viewer);
        viewer.has_picture = true;
        unlock(*viewer.bitmap_lock);
    }

    return 0;
}

// Averages the samples collected so far into the bytes of the bitmap.
update_bitmap :: (
    viewer: *Viewer
) {
    sample_scale: float32 = 1.0 / viewer.framebuffer.sample_count;

    for pixel: 0..viewer.framebuffer.color_sums.count - 1 {
        red_byte, green_byte, blue_byte := color_to_bytes(sample_scale * viewer.framebuffer.color_sums[pixel]);
        viewer.bitmap.data[pixel * 4 + 0] = cast(u8) blue_byte;
        viewer.bitmap.data[pixel * 4 + 1] = cast(u8) green_byte;
        viewer.bitmap.data[pixel * 4 + 2] = cast(u8) red_byte;
        viewer.bitmap.data[pixel * 4 + 3] = 255;
    }
}
