      #import "Atomics";
#import "Basic";
#import "GL";
#import "Math";
#import "Random";
#import "String";
#import "System";
#import "Thread";
#import "stb_image_write";
Simp  :: #import "Simp";
Input :: #import "Input";
#import "Window_Creation";

// How many threads render the picture. The default is all the logical cores, set at the start of main.
render_thread_count: s64 = 1;

run_viewer :: (
    camera: *Camera,
    world:  *Hittable
) {
    viewer: Viewer;
    viewer.camera       = camera;
    viewer.world        = world;
    viewer.thread_count = render_thread_count;
    viewer.framebuffer  = make_framebuffer(camera.image_width, camera.image_height);
    Simp.bitmap_alloc(*viewer.bitmap, cast(s32) camera.image_width, cast(s32) camera.image_height, .BGRA8);
    init(*viewer.bitmap_lock);
    defer destroy(*viewer.bitmap_lock);

    window_width:   s32 = cast(s32) camera.image_width;
    window_height:  s32 = cast(s32) camera.image_height;
    window: Window_Type = create_window(window_width, window_height, "Raytracing");
    Simp.prepare_window(window, 0);
    window_width, window_height = Simp.get_render_dimensions(window);
    Simp.set_render_target(window, .LEFT_HANDED);

    // The threads get the heap as their allocator, because Flat_Pool is not thread safe.
    render_thread: Thread;
    thread_started := thread_init(*render_thread, render_thread_proc,, context.default_allocator);
    assert(thread_started, "Could not create the render thread");
    render_thread.data = *viewer;
    thread_start(*render_thread);

    image_texture:      Simp.Texture;
    has_loaded_picture: bool;
    has_saved_picture:  bool;
    samples_in_picture: s64;
    saved_file_name:    string;
    render_started_at:  float64 = seconds_since_init();
    last_pass_at:       float64;

    FONT_SIZE :: 32;
    font := Simp.get_font_at_size("fonts", "ProggyForever-Regular.ttf", FONT_SIZE);

    quit := false;
    while !quit {
        push_allocator(context.default_allocator);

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

        // Copy the latest picture to the graphics card, when there is a new one.
        lock(*viewer.bitmap_lock);
        if viewer.has_picture && viewer.samples_in_picture != samples_in_picture {
            Simp.texture_load_from_bitmap(*image_texture, *viewer.bitmap);

            if !has_loaded_picture {
                glBindTexture(GL_TEXTURE_2D, image_texture.gl_handle);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
            }
            has_loaded_picture = true;
            last_pass_at       = seconds_since_init();
            samples_in_picture = viewer.samples_in_picture;
        }
        is_finished := viewer.is_finished;
        unlock(*viewer.bitmap_lock);

        // Save the picture once, when every sample has been taken.
        if is_finished && !has_saved_picture {
            saved_file_name   = save_picture(*viewer);
            has_saved_picture = true;
        }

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

        // Sample progress text, and once the picture is saved, where it went
        if font && has_loaded_picture {
            line_height:       s64 = font.character_height + 4;
            time_left_text: string = "";
            if !has_saved_picture {
                seconds_per_sample: float64 = (last_pass_at - render_started_at) / samples_in_picture;
                finish_at:          float64 = last_pass_at + seconds_per_sample * (camera.samples_per_pixel - samples_in_picture);
                seconds_left:           s64 = max(0, cast(s64) (finish_at - seconds_since_init()));
                time_left_text = tprint(", %:% left", seconds_left / 60, FormatInt.{value = seconds_left % 60, minimum_digits = 2});
            }
            draw_text_with_shadow(font, 10, 10 + font.character_height, tprint("Samples % / %%", samples_in_picture, camera.samples_per_pixel, time_left_text));
            if has_saved_picture {
                draw_text_with_shadow(font, 10, 10 + font.character_height + line_height, tprint("Saved to %", saved_file_name));
            }
        }

        Simp.immediate_flush();
        Simp.swap_buffers(window);

        sleep_milliseconds(10);
        reset_temporary_storage();
    }

    // Let the render thread finish its current pass before the buffers it uses go away.
    atomic_store(*viewer.should_stop, true);
    thread_is_done(*render_thread, -1);
    thread_deinit(*render_thread);
}

#scope_file

Viewer :: struct {
    camera:          *Camera;
    world:         *Hittable;
    framebuffer: Framebuffer;
    bitmap:      Simp.Bitmap; // What the window shows, converted from the framebuffer after every pass
    bitmap_lock:       Mutex; // Guards bitmap, has_picture and is_finished
    has_picture:        bool;
    is_finished:        bool; // Every sample has been taken
    samples_in_picture:  s64; // How many samples the bitmap averages
    thread_count:        s64; // How many threads render one pass
    next_row:            s64; // The next row of the current pass that no thread has taken yet
    should_stop:        bool; // Set by the window thread when it closes, read by the render threads
}

render_thread_proc :: (
    thread: *Thread
) -> s64 {
    viewer := cast(*Viewer) thread.data;

    workers := NewArray(viewer.thread_count, Thread);
    defer free(workers.data);

    while !atomic_load(*viewer.should_stop) && viewer.framebuffer.sample_count < viewer.camera.samples_per_pixel {
        // Render one pass with every worker taking rows until there are none left.
        viewer.next_row = 0;
        for * workers {
            worker_started := thread_init(it, render_rows_thread_proc);
            assert(worker_started, "Could not create a render worker");
            it.data = viewer;
            // New threads all start with the same random seed, so each gets its own.
            random_seed(*it.starting_context.random_state, random_get());
            thread_start(it);
        }
        for * workers {
            thread_is_done(it, -1);
            thread_deinit(it);
        }

        // A pass that was stopped halfway is not counted.
        if atomic_load(*viewer.should_stop) then break;
        viewer.framebuffer.sample_count += 1;

        lock(*viewer.bitmap_lock);
        update_bitmap(viewer);
        viewer.has_picture        = true;
        viewer.samples_in_picture = viewer.framebuffer.sample_count;
        unlock(*viewer.bitmap_lock);
    }

    if viewer.framebuffer.sample_count >= viewer.camera.samples_per_pixel {
        lock(*viewer.bitmap_lock);
        viewer.is_finished = true;
        unlock(*viewer.bitmap_lock);
    }

    return 0;
}

// Takes rows of the current pass until there are none left.
render_rows_thread_proc :: (
    thread: *Thread
) -> s64 {
    viewer := cast(*Viewer) thread.data;

    while !atomic_load(*viewer.should_stop) {
        pixel_row := atomic_add(*viewer.next_row, 1);
        if pixel_row >= viewer.camera.image_height break;

        camera_render_row(viewer.camera, viewer.world, *viewer.framebuffer, pixel_row);
    }

    return 0;
}

// White text with a dark shadow, so it stays readable.
draw_text_with_shadow :: (
    font: *Simp.Dynamic_Font,
    x:     s64,
    y:     s64,
    text:  string
) {
    Simp.draw_text(font, x + 1, y + 1, text, .{0, 0, 0, 1});
    Simp.draw_text(font, x,     y,     text, .{1, 1, 1, 1});
}

// Writes the finished image as a PNG next to the executable and returns its file name.
save_picture :: (
    viewer: *Viewer
) -> string {
    width:  s32 = viewer.bitmap.width;
    height: s32 = viewer.bitmap.height;

    rgb_bytes := NewArray(width * height * 3, u8);
    for pixel: 0..width * height - 1 {
        rgb_bytes[pixel * 3 + 0] = viewer.bitmap.data[pixel * 4 + 2];
        rgb_bytes[pixel * 3 + 1] = viewer.bitmap.data[pixel * 4 + 1];
        rgb_bytes[pixel * 3 + 2] = viewer.bitmap.data[pixel * 4 + 0];
    }

    file_name := tprint("raytracing_%_samples.png", viewer.framebuffer.sample_count);
    file_path := tprint("%%", path_strip_filename(get_path_of_running_executable()), file_name);
    stbi_write_png(temp_c_string(file_path), width, height, 3, rgb_bytes.data, width * 3);
    print("Saved %\n", file_path);

    return copy_string(file_name);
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
