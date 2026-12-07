#import "Basic";
#import "Flat_Pool";
#import "Math";
#import "Random";

#load "utilities.jai";
#load "hittable.jai";
#load "sphere.jai";
#load "hittable_list.jai";
#load "bvh.jai";
#load "camera.jai";

main :: () {
    // Everything allocated while rendering comes from this pool, which is released once at the end.
    pool: Flat_Pool;
    defer fini(*pool);
    push_allocator(flat_pool_allocator_proc, *pool);

    // bouncing_spheres();
    // checkered_spheres();
    // earth();
    perlin_spheres();
}

bouncing_spheres :: () {
    // World setup
    world: Hittable_List;

    checker_texture: Checker_Texture = make_checker_texture(
        0.32,
        Color.{0.2, 0.3, 0.1},
        Color.{0.9, 0.9, 0.9}
    );
    material_ground: Lambertian = make_lambertian(*checker_texture);
    sphere_ground:   Sphere     = make_sphere(.{0, -1000, 0}, 1000, *material_ground);
    hittable_list_add(*world, *sphere_ground);

    for grid_x: -11..10 {
        for grid_z: -11..10 {
            choose_material: float32 = random_get_zero_to_one_open();
            center:           Point3 = .{
                grid_x + 0.9 * random_get_zero_to_one_open(),
                0.2,
                grid_z + 0.9 * random_get_zero_to_one_open()
            };

            if length(center - Point3.{4, 0.2, 0}) > 0.9 {
                if choose_material < 0.8 {
                    // Diffuse
                    albedo: Color      = random_vector3_zero_to_one_open() * random_vector3_zero_to_one_open();
                    lambertian        := New(Lambertian);
                    lambertian.*       = make_lambertian(albedo);
                    center_end: Point3 = center + Vector3.{0, random_get_within_range(0, 0.5), 0};
                    sphere            := New(Sphere);
                    sphere.*           = make_sphere(center, center_end, 0.2, lambertian);
                    hittable_list_add(*world, sphere);
                } else if choose_material < 0.95 {
                    // Metal
                    albedo: Color   = random_vector3_within_range(0.5, 1);
                    fuzz:   float32 = random_get_within_range(0, 0.5);
                    metal          := New(Metal);
                    metal.*         = make_metal(albedo, fuzz);
                    sphere         := New(Sphere);
                    sphere.*        = make_sphere(center, 0.2, metal);
                    hittable_list_add(*world, sphere);
                } else {
                    // Glass
                    dielectric     := New(Dielectric);
                    dielectric.*    = make_dielectric(1.5);
                    sphere         := New(Sphere);
                    sphere.*        = make_sphere(center, 0.2, dielectric);
                    hittable_list_add(*world, sphere);
                }
            }
        }
    }

    material_center: Dielectric = make_dielectric(1.5);
    material_left:   Lambertian = make_lambertian(.{0.4, 0.2, 0.1});
    material_right:       Metal = make_metal(.{0.7, 0.6, 0.5}, 0.0);

    sphere_center: Sphere = make_sphere(.{ 0, 1, 0}, 1.0, *material_center);
    sphere_left:   Sphere = make_sphere(.{-4, 1, 0}, 1.0, *material_left);
    sphere_right:  Sphere = make_sphere(.{ 4, 1, 0}, 1.0, *material_right);

    hittable_list_add(*world, *sphere_center);
    hittable_list_add(*world, *sphere_left);
    hittable_list_add(*world, *sphere_right);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = 400,
        samples_per_pixel = 100,
        max_depth         = 50,
        vertical_fov      = 20,
        look_from         = .{13, 2, 3},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0.6,
        focus_distance    = 10.0
    );
    camera_render(*camera, *world_bvh);
}

checkered_spheres :: () {
    // World setup
    world: Hittable_List;

    checker_texture: Checker_Texture = make_checker_texture(
        0.32,
        Color.{0.2, 0.3, 0.1},
        Color.{0.9, 0.9, 0.9}
    );
    material_checker: Lambertian = make_lambertian(*checker_texture);

    sphere_bottom: Sphere = make_sphere(.{0, -10, 0}, 10, *material_checker);
    sphere_top:    Sphere = make_sphere(.{0,  10, 0}, 10, *material_checker);

    hittable_list_add(*world, *sphere_bottom);
    hittable_list_add(*world, *sphere_top);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = 400,
        samples_per_pixel = 100,
        max_depth         = 50,
        vertical_fov      = 20,
        look_from         = .{13, 2, 3},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0,
        focus_distance    = 10.0
    );
    camera_render(*camera, *world_bvh);
}

earth :: () {
    // World setup
    world: Hittable_List;

    earth_texture: Image_Texture = make_image_texture("images/earthmap.jpg");
    earth_surface:    Lambertian = make_lambertian(*earth_texture);
    globe:                Sphere = make_sphere(.{0, 0, 0}, 2, *earth_surface);

    hittable_list_add(*world, *globe);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = 512,
        samples_per_pixel = 100,
        max_depth         = 50,
        vertical_fov      = 20,
        look_from         = .{0, 0, 12},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0,
        focus_distance    = 10.0
    );
    camera_render(*camera, *world_bvh);
}

perlin_spheres :: () {
    // World setup
    world: Hittable_List;

    perlin_texture: Noise_Texture = make_noise_texture(4.0);
    perlin_surface:    Lambertian = make_lambertian(*perlin_texture);
    sphere_1:              Sphere = make_sphere(.{0, -1000, 0}, 1000, *perlin_surface);
    sphere_2:              Sphere = make_sphere(.{0, 2, 0}, 2, *perlin_surface);

    hittable_list_add(*world, *sphere_1);
    hittable_list_add(*world, *sphere_2);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = 400,
        samples_per_pixel = 100,
        max_depth         = 50,
        vertical_fov      = 20,
        look_from         = .{13, 2, 3},
        look_at           = .{0,  0, 0},
        view_up           = .{0,  1, 0},
        defocus_angle     = 0,
        focus_distance    = 10
    );
    camera_render(*camera, *world_bvh);
}
