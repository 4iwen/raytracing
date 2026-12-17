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
    for * viewer.bitmaps {
        Simp.bitmap_alloc(it, cast(s32) camera.image_width, cast(s32) camera.image_height, .BGRA8);
    }
    viewer.back_bitmap  = *viewer.bitmaps[0];
    viewer.ready_bitmap = *viewer.bitmaps[1];
    front_bitmap       := *viewer.bitmaps[2]; // The one the window uploads, only the window thread touches it.
    init(*viewer.bitmap_lock);
    defer destroy(*viewer.bitmap_lock);

    window_width:   s32 = INITIAL_WINDOW_WIDTH;
    window_height:  s32 = INITIAL_WINDOW_HEIGHT;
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

    view_zoom:   float32 = 1;
    view_offset: Vector2;
    is_panning:  bool;
    last_mouse:  Vector2;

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

        fit_scale:     float32 = min(cast(float32) window_width / camera.image_width, cast(float32) window_height / camera.image_height);
        fitted_size:   Vector2 = .{camera.image_width * fit_scale, camera.image_height * fit_scale};
        fitted_origin: Vector2 = .{(window_width - fitted_size.x) / 2, (window_height - fitted_size.y) / 2};

        mouse_x, mouse_y, has_mouse := get_mouse_pointer_position(window, false);
        mouse := Vector2.{cast(float32) mouse_x, cast(float32) mouse_y};

        for Input.events_this_frame {
            if it.type == .QUIT then quit = true;
            if it.type == .KEYBOARD && it.key_code == .MOUSE_BUTTON_MIDDLE then is_panning = it.key_pressed != 0;
            if it.type == .MOUSE_WHEEL && has_mouse {
                // Zoom in on the point under the mouse.
                new_zoom: float32 = clamp(view_zoom * pow(ZOOM_PER_WHEEL_STEP, cast(float32) it.wheel_delta / WHEEL_UNITS_PER_STEP), MIN_ZOOM, MAX_ZOOM);
                picture_origin: Vector2 = fitted_origin + view_offset;
                view_offset = mouse - (mouse - picture_origin) * (new_zoom / view_zoom) - fitted_origin;
                view_zoom   = new_zoom;
            }
            if it.type == .KEYBOARD && it.key_pressed && it.key_code == cast(Input.Key_Code) #char "F" {
                // Fit the picture to the window.
                view_zoom   = 1;
                view_offset = .{0, 0};
            }
            if it.type == .KEYBOARD && it.key_pressed && it.key_code == .ESCAPE then quit = true;
        }

        if is_panning && has_mouse then view_offset += mouse - last_mouse;
        last_mouse = mouse;

        // Take the latest finished picture, when there is a new one.
        lock(*viewer.bitmap_lock);
        has_new_picture := viewer.has_picture && viewer.samples_in_picture != samples_in_picture;
        if has_new_picture {
            swap(*front_bitmap, *viewer.ready_bitmap);
            samples_in_picture = viewer.samples_in_picture;
        }
        is_finished := viewer.is_finished;
        unlock(*viewer.bitmap_lock);

        // Copy the picture to the graphics card, without the render threads having to wait for it.
        if has_new_picture {
            Simp.texture_load_from_bitmap(*image_texture, front_bitmap);

            if !has_loaded_picture {
                glBindTexture(GL_TEXTURE_2D, image_texture.gl_handle);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
            }
            has_loaded_picture = true;
            last_pass_at       = seconds_since_init();
        }

        // Save the picture once, when every sample has been taken.
        if is_finished && !has_saved_picture {
            saved_file_name   = save_picture(*viewer, front_bitmap);
            has_saved_picture = true;
        }

        Simp.clear_render_target(0.1, 0.1, 0.1, 1);
        if has_loaded_picture {
            Simp.set_shader_for_images(*image_texture);
            Simp.immediate_begin();
            picture_left:   float32 = fitted_origin.x + view_offset.x;
            picture_top:    float32 = fitted_origin.y + view_offset.y;
            picture_right:  float32 = picture_left + fitted_size.x * view_zoom;
            picture_bottom: float32 = picture_top  + fitted_size.y * view_zoom;
            Simp.immediate_quad(
                .{picture_left,  picture_top},
                .{picture_right, picture_top},
                .{picture_right, picture_bottom},
                .{picture_left,  picture_bottom}
            );
        }
        Simp.immediate_flush();

        if font {
            line_height:       s64 = font.character_height + 4;
            
            // Top left: Sample progress text, and once the picture is saved, where it went
            time_left_text: string = "";
            if !has_saved_picture && has_loaded_picture {
                seconds_per_sample: float64 = (last_pass_at - render_started_at) / samples_in_picture;
                finish_at:          float64 = last_pass_at + seconds_per_sample * (camera.samples_per_pixel - samples_in_picture);
                seconds_left:           s64 = max(0, cast(s64) (finish_at - seconds_since_init()));
                time_left_text = tprint(", %:% left", seconds_left / 60, FormatInt.{value = seconds_left % 60, minimum_digits = 2});
            }
            draw_text_with_shadow(font, 10, 10 + font.character_height, tprint("Samples % / %%", samples_in_picture, camera.samples_per_pixel, time_left_text));
            if has_saved_picture {
                draw_text_with_shadow(font, 10, 10 + font.character_height + line_height, tprint("Saved to %", saved_file_name));
            }

            // Top right: Zoom and controls
            zoom_percent: s64 = cast(s64) (fit_scale * view_zoom * 100 + 0.5);
            right_lines := string.[tprint("Zoom %\%", zoom_percent), "Scroll wheel: zoom", "Middle button drag: pan", "F: fit to window"];
            for right_lines {
                text_width := Simp.prepare_text(font, it);
                draw_text_with_shadow(font, window_width - text_width - 10, 10 + font.character_height + it_index * line_height, it);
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

INITIAL_WINDOW_WIDTH  :: 1280;
INITIAL_WINDOW_HEIGHT ::  720;

ZOOM_PER_WHEEL_STEP :: 1.2;
MIN_ZOOM            :: 0.1;
MAX_ZOOM            :: 50.0;
#if OS == .MACOS {
    WHEEL_UNITS_PER_STEP :: 10.0;
} else {
    WHEEL_UNITS_PER_STEP :: 120.0;
}

Viewer :: struct {
    camera:            *Camera;
    world:           *Hittable;
    framebuffer:   Framebuffer;
    bitmaps: [3]   Simp.Bitmap; // The back, ready and front bitmaps, swapped by pointer so nothing is ever copied
    back_bitmap:  *Simp.Bitmap; // The pass in progress, converted row by row by the render threads
    ready_bitmap: *Simp.Bitmap; // The last finished pass, waiting for the window to take it
    bitmap_lock:         Mutex; // Guards ready_bitmap, has_picture, is_finished and samples_in_picture
    has_picture:          bool;
    is_finished:          bool; // Every sample has been taken
    samples_in_picture:    s64; // How many samples the bitmap averages
    thread_count:          s64; // How many threads render one pass
    next_row:              s64; // The next row of the current pass that no thread has taken yet
    should_stop:          bool; // Set by the window thread when it closes, read by the render threads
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
        swap(*viewer.back_bitmap, *viewer.ready_bitmap);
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
        update_bitmap_row(viewer, pixel_row);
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

// Averages the samples of one row, including the one that was just added, into the bytes of the back bitmap.
update_bitmap_row :: (
    viewer:    *Viewer,
    pixel_row:  s64
) {
    sample_scale: float32 = 1.0 / (viewer.framebuffer.sample_count + 1);

    for pixel_column: 0..viewer.camera.image_width - 1 {
        pixel := pixel_row * viewer.camera.image_width + pixel_column;
        red_byte, green_byte, blue_byte := color_to_bytes(sample_scale * viewer.framebuffer.color_sums[pixel]);
        viewer.back_bitmap.data[pixel * 4 + 0] = cast(u8) blue_byte;
        viewer.back_bitmap.data[pixel * 4 + 1] = cast(u8) green_byte;
        viewer.back_bitmap.data[pixel * 4 + 2] = cast(u8) red_byte;
        viewer.back_bitmap.data[pixel * 4 + 3] = 255;
    }
}
