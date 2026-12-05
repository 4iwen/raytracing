#import "Basic";

#load "utilities.jai";
#load "hittable.jai";
#load "sphere.jai";
#load "hittable_list.jai";
#load "camera.jai";

main :: () {
    // World setup
    sphere_1: Sphere = make_sphere(.{0, 0, -1}, 0.5);
    sphere_2: Sphere = make_sphere(.{0, -100.5, -1}, 100);
    world: Hittable_List;
    hittable_list_add(*world, *sphere_1);
    hittable_list_add(*world, *sphere_2);
    
    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = 720,
        samples_per_pixel = 100,
        max_depth         = 50
    );
    camera_render(*camera, *world);
}
