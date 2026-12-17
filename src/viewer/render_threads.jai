#import "Atomics";
#import "Basic";
#import "Random";
#import "Thread";

// How many threads render the picture. The default is all the logical cores, set at the start of main.
render_thread_count: s64 = 1;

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

#scope_file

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
