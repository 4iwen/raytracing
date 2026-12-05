#import "Basic";

#load "utilities.jai";
#load "hittable.jai";
#load "sphere.jai";
#load "hittable_list.jai";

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
    t := (unit_direction.y + 1.0) / 2;
    blue  := Color.{0.5, 0.7, 1.0};
    white := Color.{1.0, 1.0, 1.0};
    return lerp(white, blue, t);
}

main :: () {
    // Image dimensions config.
    aspect_ratio: float32 = 16.0 / 9.0;
    image_width:  s64 = 1920;

    // Calculate the image height based on the image width and the aspect ratio.
    image_height: s64 = cast(s64) (cast(float32) image_width / aspect_ratio);
    // Ensure that it is atleast 1.
    image_height      = ifx image_height < 1 then 1 else image_height;

    // World setup
    sphere_1 := make_sphere(.{0, 0, -1}, 0.5);
    sphere_2 := make_sphere(.{0, -100.5, -1}, 100);

    world: Hittable_List;
    hittable_list_add(*world, *sphere_1);
    hittable_list_add(*world, *sphere_2);
    

    // Camera setup
    focal_length:    float32 = 1.0;
    viewport_height: float32 = 2.0;
    viewport_width:  float32 = viewport_height * (cast(float32)image_width / image_height);
    camera_center           := Point3.{0, 0 ,0}; 

    // Setup the vectors across the horizontal and down the vertical viewport edges.
    //
    //               viewport_u -->
    //            *-----------------*
    // viewport_v |                 |
    //     |      |                 |
    //     v      |                 |
    //            *-----------------*
    //
    viewport_u := Vector3.{viewport_width, 0, 0};
    viewport_v := Vector3.{0, -viewport_height, 0};

    // Calculate the horizontal and vertical delta vectors from pixel to pixel.
    pixel_delta_u: Vector3 = viewport_u / cast(float32) image_width;
    pixel_delta_v: Vector3 = viewport_v / cast(float32) image_height;

    // Calculate the location of the upper left pixel.
    viewport_upper_left: Point3 =
        camera_center - Vector3.{0, 0, focal_length} - viewport_u / 2 - viewport_v / 2;
    pixel00_location: Point3 = viewport_upper_left + (pixel_delta_u + pixel_delta_v) / 2;

    // Rendering
    print("P3\n% %\n255\n", image_width, image_height);
    for j: 0..image_height - 1 {
        print("\rScanlines remaining: % ", image_height - j, to_standard_error = true);
        for i: 0..image_width - 1 {
            pixel_center:   Point3 = pixel00_location +
                                     (cast(float32) i * pixel_delta_u) +
                                     (cast(float32) j * pixel_delta_v);
            ray_direction: Vector3 = pixel_center - camera_center;
            ray := Ray.{camera_center, ray_direction};

            pixel_color := ray_color(ray, *world); 
            write_color(pixel_color);
        }
    }
    print("\rDone.                 \n", to_standard_error = true);
}
