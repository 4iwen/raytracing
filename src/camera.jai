Camera :: struct {
    aspect_ratio: float32 = 1.0; // Ratio of image width over height
    image_width:      s64 = 100; // Rendered image width in pixel count
    
    image_height:        s64; // Rendered image height in pixel count
    center:           Point3; // Centre of camera
    pixel00_location: Point3; // Location of pixel [0, 0] 
    pixel_delta_u:   Vector3; // Offset to pixel to the right
    pixel_delta_v:   Vector3; // Offset to pixel below
}

make_camera :: (
    aspect_ratio: float32,
    image_width:  s64
) -> Camera {
    camera: Camera;
    camera.aspect_ratio = aspect_ratio;
    camera.image_width  = image_width;
    using,except(aspect_ratio, image_width) camera;

    // Calculate the image height based on the image width and the aspect ratio.
    image_height = cast(s64) (cast(float32) image_width / aspect_ratio);
    // Ensure that it is atleast 1.
    image_height = ifx image_height < 1 then 1 else image_height;

    center                   = .{0, 0, 0};
    focal_length:    float32 = 1.0;
    viewport_height: float32 = 2.0;
    viewport_width:  float32 = viewport_height * (cast(float32)image_width / image_height);

    // Setup the vectors across the horizontal and down the vertical viewport edges.
    //
    //               viewport_u -->
    //            *-----------------*
    // viewport_v |                 |
    //     |      |                 |
    //     v      |                 |
    //            *-----------------*
    //
    viewport_u: Vector3 = .{viewport_width, 0, 0};
    viewport_v: Vector3 = .{0, -viewport_height, 0};

    // Calculate the horizontal and vertical delta vectors from pixel to pixel.
    pixel_delta_u = viewport_u / cast(float32) image_width;
    pixel_delta_v = viewport_v / cast(float32) image_height;

    // Calculate the location of the upper left pixel.
    viewport_upper_left: Point3 =
        center - Vector3.{0, 0, focal_length} - viewport_u / 2 - viewport_v / 2;
    pixel00_location = viewport_upper_left + (pixel_delta_u + pixel_delta_v) / 2;

    return camera;
}

camera_render :: (
    camera: *Camera,
    world:  *Hittable
) {
    using camera;

    print("P3\n% %\n255\n", image_width, image_height);
    for j: 0..image_height - 1 {
        print("\rScanlines remaining: % ", image_height - j, to_standard_error = true);
        for i: 0..image_width - 1 {
            pixel_center:   Point3 = pixel00_location +
                                     (cast(float32) i * pixel_delta_u) +
                                     (cast(float32) j * pixel_delta_v);
            ray_direction: Vector3 = pixel_center - center;
            ray:               Ray = .{center, ray_direction};
            pixel_color:     Color = ray_color(ray, world); 
            write_color(pixel_color);
        }
    }
    print("\rDone.                 \n", to_standard_error = true);
}

#scope_file

ray_color :: (
    ray:    Ray,
    world: *Hittable
) -> Color {
    did_hit, record := hit(world, ray, Interval.{0, FLOAT32_INFINITY});
    if did_hit {
        return (record.normal + Color.{1, 1, 1}) / 2;
    }

    // "sky color"
    unit_direction: Vector3 = normalize(ray.direction);
    t:              float32 = (unit_direction.y + 1.0) / 2;
    blue:             Color = .{0.5, 0.7, 1.0};
    white:            Color = .{1.0, 1.0, 1.0};
    return lerp(white, blue, t);
}

