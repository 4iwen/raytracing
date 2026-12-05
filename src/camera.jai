#import "Random";

#load "material.jai";

Camera :: struct {
    aspect_ratio:  float32 = 1.0; // Ratio of image width over height
    image_width:       s64 = 100; // Rendered image width in pixel count
    samples_per_pixel: s64 = 10;  // Count of random samples for each pixel
    max_depth:         s64 = 10;  // Maximum number of ray bounces into scene 
    
    image_height:            s64; // Rendered image height in pixel count
    pixel_samples_scale: float32; // Color scale factor for a sum of pixel samples
    center:               Point3; // Centre of camera
    pixel00_location:     Point3; // Location of pixel [0, 0] 
    pixel_delta_u:       Vector3; // Offset to pixel to the right
    pixel_delta_v:       Vector3; // Offset to pixel below
}

make_camera :: (
    aspect_ratio:      float32,
    image_width:       s64,
    samples_per_pixel: s64,
    max_depth:         s64
) -> Camera {
    camera: Camera;
    camera.aspect_ratio       = aspect_ratio;
    camera.image_width        = image_width;
    camera.samples_per_pixel  = samples_per_pixel;
    camera.max_depth          = max_depth;
    using,except(aspect_ratio, image_width, samples_per_pixel, max_depth) camera;

    // Calculate the image height based on the image width and the aspect ratio.
    image_height = cast(s64) (cast(float32) image_width / aspect_ratio);
    // Ensure that it is atleast 1.
    image_height = ifx image_height < 1 then 1 else image_height;

    pixel_samples_scale = 1.0 / samples_per_pixel;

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
    for pixel_row: 0..image_height - 1 {
        print("\rScanlines remaining: % ", image_height - pixel_row, to_standard_error = true);
        for pixel_column: 0..image_width - 1 {
            pixel_color: Color = .{0, 0, 0};
            for sample: 0..samples_per_pixel - 1 {
                ray: Ray = camera_get_ray(camera, pixel_column, pixel_row);
                pixel_color += ray_color(ray, max_depth, world);
            }
            write_color(pixel_samples_scale * pixel_color);
        }
    }
    print("\rDone.                 \n", to_standard_error = true);
}

#scope_file

// Construct a camera ray originating from the origin and directed at randomly sampled
// point around the pixel location (pixel_column, pixel_row).
camera_get_ray :: (
    camera:       *Camera,
    pixel_column: s64,
    pixel_row:    s64
) -> Ray {
    using camera;
    
    offset:      Vector3 = sample_square();
    pixel_sample: Point3 = pixel00_location +
                           ((pixel_column + offset.x) * pixel_delta_u) +
                           ((pixel_row + offset.y) * pixel_delta_v);
    ray_origin:     Point3 = center;
    ray_direction: Vector3 = pixel_sample - ray_origin;

    return Ray.{ray_origin, ray_direction};
}

// Returns the vector to a random point in the [-0.5, -0.5]-[+0.5, +0.5] unit square.
sample_square :: () -> Vector3 {
    return Vector3.{
        random_get_zero_to_one_open() - 0.5,
        random_get_zero_to_one_open() - 0.5,
        0
    };
}

ray_color :: (
    ray:    Ray,
    depth:  s64,
    world: *Hittable
) -> Color {
    // If we've exceeded the ray bounce limit, no more light is gathered.
    if depth <= 0 {
        return Color.{0, 0, 0};
    }

    did_hit, record := hit(world, ray, Interval.{0.001, FLOAT32_INFINITY});
    if did_hit {
        did_scatter, attenuation, scattered := scatter(record.material, ray, record);
        if did_scatter {
            return attenuation * ray_color(scattered, depth - 1, world);
        }
        
        return Color.{0, 0, 0};
    }

    // "sky color"
    unit_direction: Vector3 = normalize(ray.direction);
    t:              float32 = (unit_direction.y + 1.0) / 2;
    blue:             Color = .{0.5, 0.7, 1.0};
    white:            Color = .{1.0, 1.0, 1.0};
    return lerp(white, blue, t);
}

