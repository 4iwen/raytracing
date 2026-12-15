#import "Basic";
#import "Math";
#import "Random";

#load "material.jai";
#load "framebuffer.jai";

Camera :: struct {
    // Configurable properties.
    aspect_ratio:   float32 = 1.0;         // Ratio of image width over height
    image_width:        s64 = 100;         // Rendered image width in pixel count
    samples_per_pixel:  s64 = 10;          // Count of random samples for each pixel
    max_depth:          s64 = 10;          // Maximum number of ray bounces into scene
    background_color: Color = .{0, 0, 0};  // Scene background color
    vertical_fov:   float32 = 90;          // Vertical view angle (field of view)
    look_from:       Point3 = .{0, 0, 0};  // Point camera is looking from
    look_at:         Point3 = .{0, 0, -1}; // Point camera is looking at
    view_up:        Vector3 = .{0, 1, 0};  // Camera-relative "up" direction
    defocus_angle:  float32 = 0;           // Variation angle of rays through each pixel
    focus_distance: float32 = 10;          // Distance from camera look_from point to plane of perfect focus

    // Calculated by initialize, which make_camera calls.
    image_height:            s64; // Rendered image height in pixel count
    pixel_samples_scale: float32; // Color scale factor for a sum of pixel samples
    center:               Point3; // Center of camera
    pixel00_location:     Point3; // Location of pixel [0, 0]
    pixel_delta_u:       Vector3; // Offset to pixel to the right
    pixel_delta_v:       Vector3; // Offset to pixel below
    frame_u:             Vector3; // Camera frame basis vector, pointing to camera right
    frame_v:             Vector3; // Camera frame basis vector, pointing to camera up
    frame_w:             Vector3; // Camera frame basis vector, pointing opposite the view direction
    defocus_disk_u:      Vector3; // Defocus disk horizontal radius
    defocus_disk_v:      Vector3; // Defocus disk vertical radius
}

make_camera :: (
    aspect_ratio:   float32,
    image_width:        s64,
    samples_per_pixel:  s64,
    max_depth:          s64,
    background_color: Color,
    vertical_fov:   float32,
    look_from:       Point3,
    look_at:         Point3,
    view_up:        Vector3,
    defocus_angle:  float32,
    focus_distance: float32
) -> Camera {
    camera: Camera;
    camera.aspect_ratio      = aspect_ratio;
    camera.image_width       = image_width;
    camera.samples_per_pixel = samples_per_pixel;
    camera.max_depth         = max_depth;
    camera.background_color  = background_color;
    camera.vertical_fov      = vertical_fov;
    camera.look_from         = look_from;
    camera.look_at           = look_at;
    camera.view_up           = view_up;
    camera.defocus_angle     = defocus_angle;
    camera.focus_distance    = focus_distance;
    initialize(*camera);
    return camera;
}

// Adds one more sample to every pixel of the framebuffer, which must have the size of the camera image.
camera_render_pass :: (
    camera:      *Camera,
    world:       *Hittable,
    framebuffer: *Framebuffer
) {
    using camera;

    for pixel_row: 0..image_height - 1 {
        for pixel_column: 0..image_width - 1 {
            ray: Ray = get_ray(camera, pixel_column, pixel_row);
            framebuffer.color_sums[
                pixel_row * image_width + pixel_column
            ] += ray_color(ray, max_depth, world, background_color);
        }
    }

    framebuffer.sample_count += 1;
}

#scope_file

// Calculates everything in the camera that is derived from the configurable properties.
initialize :: (
    camera: *Camera
) {
    using camera;

    // Calculate the image height based on the image width and the aspect ratio.
    image_height = cast(s64) (cast(float32) image_width / aspect_ratio);
    // Ensure that it is at least 1.
    image_height = ifx image_height < 1 then 1 else image_height;

    pixel_samples_scale = 1.0 / samples_per_pixel;

    center = look_from;

    // Determine viewport dimensions.
    vertical_fov_radians: float32 = degrees_to_radians(vertical_fov);
    // Half of the viewport height at a distance of 1 from the camera.
    half_height_ratio:    float32 = tan(vertical_fov_radians / 2);
    viewport_height:      float32 = 2 * half_height_ratio * focus_distance;
    viewport_width:       float32 = viewport_height * (cast(float32)image_width / image_height);

    // Calculate the u, v, w unit basis vectors for the camera coordinate frame.
    frame_w = normalize(look_from - look_at);
    assert(length_squared(cross(view_up, frame_w)) > 0, "view_up must not be parallel to the view direction");
    frame_u = normalize(cross(view_up, frame_w));
    frame_v = cross(frame_w, frame_u);

    // Setup the vectors across the horizontal and down the vertical viewport edges.
    //
    //               viewport_u -->
    //            *-----------------*
    // viewport_v |                 |
    //     |      |                 |
    //     v      |                 |
    //            *-----------------*
    //
    viewport_u: Vector3 = viewport_width * frame_u;   // Vector across viewport horizontal edge
    viewport_v: Vector3 = viewport_height * -frame_v; // Vector down viewport vertical edge

    // Calculate the horizontal and vertical delta vectors from pixel to pixel.
    pixel_delta_u = viewport_u / cast(float32) image_width;
    pixel_delta_v = viewport_v / cast(float32) image_height;

    // Calculate the location of the upper left pixel.
    viewport_upper_left: Point3 =
        center - (focus_distance * frame_w) - viewport_u / 2 - viewport_v / 2;
    pixel00_location = viewport_upper_left + (pixel_delta_u + pixel_delta_v) / 2;

    // Calculate the camera defocus disk basis vectors.
    defocus_radius: float32 = focus_distance * tan(degrees_to_radians(defocus_angle / 2));
    defocus_disk_u          = frame_u * defocus_radius;
    defocus_disk_v          = frame_v * defocus_radius;
}

// Construct a camera ray originating from the defocus disk and directed at randomly
// sampled point around the pixel location (pixel_column, pixel_row).
get_ray :: (
    camera:       *Camera,
    pixel_column: s64,
    pixel_row:    s64
) -> Ray {
    using camera;

    offset:      Vector3 = sample_square();
    pixel_sample: Point3 = pixel00_location +
                           ((pixel_column + offset.x) * pixel_delta_u) +
                           ((pixel_row + offset.y) * pixel_delta_v);
    ray_origin:     Point3 = ifx defocus_angle <= 0 then center else sample_defocus_disk(camera);
    ray_direction: Vector3 = pixel_sample - ray_origin;
    ray_time:      float32 = random_get_zero_to_one_open();

    return make_ray(ray_origin, ray_direction, ray_time);
}

// Returns the vector to a random point in the [-0.5, -0.5]-[+0.5, +0.5] unit square.
sample_square :: () -> Vector3 {
    return Vector3.{
        random_get_zero_to_one_open() - 0.5,
        random_get_zero_to_one_open() - 0.5,
        0
    };
}

// Returns a random point in the camera defocus disk.
sample_defocus_disk :: (
    camera: *Camera
) -> Point3 {
    using camera;

    unit_disk_point: Vector3 = random_vector3_in_unit_disk();
    return center + (unit_disk_point.x * defocus_disk_u) + (unit_disk_point.y * defocus_disk_v);
}

ray_color :: (
    ray:               Ray,
    depth:             s64,
    world:            *Hittable,
    background_color:  Color
) -> Color {
    // If we've exceeded the ray bounce limit, no more light is gathered.
    if depth <= 0 {
        return Color.{0, 0, 0};
    }

    did_hit, record := hittable_hit(world, ray, make_interval(0.001, FLOAT32_INFINITY));

    // If the ray hits nothing, return the background color.
    if !did_hit {
        return background_color;
    }

    color_from_emission: Color = material_emit(record.material, record.uv, record.position);

    did_scatter, attenuation, scattered := material_scatter(record.material, ray, record);
    if !did_scatter {
        return color_from_emission;
    }

    color_from_scatter: Color = attenuation * ray_color(scattered, depth - 1, world, background_color);

    return color_from_emission + color_from_scatter;
}
