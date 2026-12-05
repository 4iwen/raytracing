#import "Basic";

#load "utilities.jai";
#load "hittable.jai";
#load "sphere.jai";
#load "hittable_list.jai";
#load "camera.jai";

main :: () {
    // World setup
    material_ground: Lambertian = make_lambertian(.{0.8, 0.8, 0.0});
    material_center: Lambertian = make_lambertian(.{0.1, 0.2, 0.5});
    material_left:   Dielectric = make_dielectric(1.5);
    material_bubble: Dielectric = make_dielectric(1.0 / 1.5);
    material_right:       Metal = make_metal(.{0.8, 0.6, 0.2}, 1.0);

    sphere_ground: Sphere = make_sphere(.{ 0.0, -100.5, -1.0}, 100.0, *material_ground);
    sphere_center: Sphere = make_sphere(.{ 0.0,    0.0, -1.2},   0.5, *material_center);
    sphere_left:   Sphere = make_sphere(.{-1.0,    0.0, -1.0},   0.5, *material_left);
    sphere_bubble: Sphere = make_sphere(.{-1.0,    0.0, -1.0},   0.4, *material_bubble);
    sphere_right:  Sphere = make_sphere(.{ 1.0,    0.0, -1.0},   0.5, *material_right);

    world: Hittable_List;
    hittable_list_add(*world, *sphere_ground);
    hittable_list_add(*world, *sphere_center);
    hittable_list_add(*world, *sphere_left);
    hittable_list_add(*world, *sphere_bubble);
    hittable_list_add(*world, *sphere_right);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = 400,
        samples_per_pixel = 100,
        max_depth         = 50,
        vertical_fov      = 20,
        look_from         = .{-2, 2, 1},
        look_at           = .{0, 0, -1},
        view_up           = .{0, 1, 0},
        defocus_angle     = 10.0,
        focus_distance    = 3.4
    );
    camera_render(*camera, *world);
}
