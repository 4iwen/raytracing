#import "Basic";
#import "Command_Line";
#import "File";
#import "Flat_Pool";
#import "Math";
#import "Random";
#import "System";

#load "utilities.jai";
#load "hittable.jai";
#load "sphere.jai";
#load "planar_primitive.jai";
#load "quad.jai";
#load "triangle.jai";
#load "ellipse.jai";
#load "annulus.jai";
#load "hittable_list.jai";
#load "bvh.jai";
#load "camera.jai";
#load "viewer.jai";

IMAGE_WIDTH       :: 1280; // Image width in pixel count
SAMPLES_PER_PIXEL ::  500; // Count of random samples for each pixel
MAX_DEPTH         ::   50; // Maximum number of ray bounces into the scene

Arguments :: struct {
    threads: s64; // How many threads render the picture, the default is all the logical cores
}

main :: () {
    // Relative paths such as images/ start from the project folder, wherever the program is run from.
    set_working_directory(tprint("%../", path_strip_filename(get_path_of_running_executable())));

    success, arguments, is_set := parse_arguments(Arguments);
    if !success then return;
    render_thread_count = ifx is_set.threads then max(1, arguments.threads) else get_number_of_processors(.ALL_LOGICAL);

    // Everything allocated while rendering comes from this pool, which is released once at the end.
    pool: Flat_Pool;
    defer fini(*pool);
    push_allocator(flat_pool_allocator_proc, *pool);

    // bouncing_spheres();
    // checkered_spheres();
    // earth();
    // perlin_spheres();
    // quads();
    // simple_light();
    // cornell_box();
    showcase();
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
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0.7, 0.8, 1},
        vertical_fov      = 20,
        look_from         = .{13, 2, 3},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0.6,
        focus_distance    = 10.0
    );
    run_viewer(*camera, *world_bvh);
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
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0.7, 0.8, 1},
        vertical_fov      = 20,
        look_from         = .{13, 2, 3},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0,
        focus_distance    = 10.0
    );
    run_viewer(*camera, *world_bvh);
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
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0.7, 0.8, 1},
        vertical_fov      = 20,
        look_from         = .{0, 0, 12},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0,
        focus_distance    = 10.0
    );
    run_viewer(*camera, *world_bvh);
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
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0.7, 0.8, 1},
        vertical_fov      = 20,
        look_from         = .{13, 2, 3},
        look_at           = .{0,  0, 0},
        view_up           = .{0,  1, 0},
        defocus_angle     = 0,
        focus_distance    = 10
    );
    run_viewer(*camera, *world_bvh);
}

quads :: () {
    // World setup
    world: Hittable_List;

    // Materials
    left_red:     Lambertian = make_lambertian(.{1.0, 0.2, 0.2});
    back_green:   Lambertian = make_lambertian(.{0.2, 1.0, 0.2});
    right_blue:   Lambertian = make_lambertian(.{0.2, 0.2, 1.0});
    upper_orange: Lambertian = make_lambertian(.{1.0, 0.5, 0.0});
    lower_teal:   Lambertian = make_lambertian(.{0.2, 0.8, 0.8});

    // Quads
    quad_left:  Quad = make_quad(.{-3, -2,  5}, .{0, 0, -4}, .{0, 4,  0}, *left_red);
    quad_back:  Quad = make_quad(.{-2, -2,  0}, .{4, 0,  0}, .{0, 4,  0}, *back_green);
    quad_right: Quad = make_quad(.{ 3, -2,  1}, .{0, 0,  4}, .{0, 4,  0}, *right_blue);
    quad_upper: Quad = make_quad(.{-2,  3,  1}, .{4, 0,  0}, .{0, 0,  4}, *upper_orange);
    quad_lower: Quad = make_quad(.{-2, -3,  5}, .{4, 0,  0}, .{0, 0, -4}, *lower_teal);

    hittable_list_add(*world, *quad_left);
    hittable_list_add(*world, *quad_back);
    hittable_list_add(*world, *quad_right);
    hittable_list_add(*world, *quad_upper);
    hittable_list_add(*world, *quad_lower);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 1.0,
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0.7, 0.8, 1},
        vertical_fov      = 80,
        look_from         = .{0, 0, 9},
        look_at           = .{0, 0, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0,
        focus_distance    = 10
    );
    run_viewer(*camera, *world_bvh);
}

simple_light :: () {
    // World setup
    world: Hittable_List;

    perlin_texture: Noise_Texture = make_noise_texture(4.0);
    perlin_surface:    Lambertian = make_lambertian(*perlin_texture);
    sphere_1:              Sphere = make_sphere(.{0, -1000, 0}, 1000, *perlin_surface);
    sphere_2:              Sphere = make_sphere(.{0, 2, 0}, 2, *perlin_surface);

    light_material: Diffuse_Light = make_diffuse_light(.{4, 4, 4});
    light_sphere:          Sphere = make_sphere(.{0, 7, 0}, 2, *light_material);
    light_quad:              Quad = make_quad(.{3, 1, -2}, .{2, 0, 0}, .{0, 2, 0}, *light_material);

    hittable_list_add(*world, *sphere_1);
    hittable_list_add(*world, *sphere_2);
    hittable_list_add(*world, *light_sphere);
    hittable_list_add(*world, *light_quad);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0, 0, 0},
        vertical_fov      = 20,
        look_from         = .{26, 3, 6},
        look_at           = .{0,  2, 0},
        view_up           = .{0,  1, 0},
        defocus_angle     = 0,
        focus_distance    = 10
    );
    run_viewer(*camera, *world_bvh);
}

cornell_box :: () {
    // World setup
    world: Hittable_List;

    // Materials
    red:      Lambertian = make_lambertian(.{0.65, 0.05, 0.05});
    white:    Lambertian = make_lambertian(.{0.73, 0.73, 0.73});
    green:    Lambertian = make_lambertian(.{0.12, 0.45, 0.15});
    light: Diffuse_Light = make_diffuse_light(.{15, 15, 15});

    // The five walls and the light
    quad_green:   Quad = make_quad(.{555, 0, 0}, .{0, 555, 0}, .{0, 0, 555}, *green);
    quad_red:     Quad = make_quad(.{0, 0, 0}, .{0, 555, 0}, .{0, 0, 555}, *red);
    quad_light:   Quad = make_quad(.{343, 554, 332}, .{-130, 0, 0}, .{0, 0, -105}, *light);
    quad_floor:   Quad = make_quad(.{0, 0, 0}, .{555, 0, 0}, .{0, 0, 555}, *white);
    quad_ceiling: Quad = make_quad(.{555, 555, 555}, .{-555, 0, 0}, .{0, 0, -555}, *white);
    quad_back:    Quad = make_quad(.{0, 0, 555}, .{555, 0, 0}, .{0, 555, 0}, *white);

    hittable_list_add(*world, *quad_green);
    hittable_list_add(*world, *quad_red);
    hittable_list_add(*world, *quad_light);
    hittable_list_add(*world, *quad_floor);
    hittable_list_add(*world, *quad_ceiling);
    hittable_list_add(*world, *quad_back);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 1.0,
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0, 0, 0},
        vertical_fov      = 40,
        look_from         = .{278, 278, -800},
        look_at           = .{278, 278, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0,
        focus_distance    = 10
    );
    run_viewer(*camera, *world_bvh);
}

// Everything the renderer supports in one scene: every material, every texture, stationary and
// moving spheres, quads, triangles, ellipses, rings, lights, defocus blur and a BVH.
showcase :: () {
    // World setup
    world: Hittable_List;

    // Floor: checker texture on a quad
    floor_checker: Checker_Texture = make_checker_texture(0.64, Color.{0.2, 0.3, 0.1}, Color.{0.9, 0.9, 0.9});
    floor_material:     Lambertian = make_lambertian(*floor_checker);
    floor:                    Quad = make_quad(.{-20, 0, -10}, .{40, 0, 0}, .{0, 0, 40}, *floor_material);
    hittable_list_add(*world, *floor);

    // Backdrop: image texture on a quad, which shows the quad's (u, v) coordinates
    earth_texture: Image_Texture = make_image_texture("images/earthmap.jpg");
    poster_material:  Lambertian = make_lambertian(*earth_texture);
    poster:                  Quad = make_quad(.{-5, 0.5, -5}, .{10, 0, 0}, .{0, 5, 0}, *poster_material);
    hittable_list_add(*world, *poster);

    // Side walls: solid color quads
    wall_red:  Lambertian = make_lambertian(.{0.9, 0.2, 0.2});
    wall_blue: Lambertian = make_lambertian(.{0.2, 0.3, 0.9});
    quad_left_wall:  Quad = make_quad(.{-8.5, 0,  8}, .{0, 0, -16}, .{0, 6, 0}, *wall_red);
    quad_right_wall: Quad = make_quad(.{ 8.5, 0, -8}, .{0, 0,  16}, .{0, 6, 0}, *wall_blue);
    hittable_list_add(*world, *quad_left_wall);
    hittable_list_add(*world, *quad_right_wall);

    // Emissive painting on the right wall
    painting_texture:  Image_Texture = make_image_texture("images/starry_night.jpg");
    painting_material: Diffuse_Light = make_diffuse_light(*painting_texture);
    painting:                   Quad = make_quad(.{8.45, 1.0, -4.5}, .{0, 0, 5.4}, .{0, 4.3, 0}, *painting_material);
    hittable_list_add(*world, *painting);

    // Back row, left to right: Perlin noise, image, glass, polished metal, fuzzy metal
    noise_texture: Noise_Texture = make_noise_texture(4.0);
    noise_material:   Lambertian = make_lambertian(*noise_texture);
    sphere_noise:         Sphere = make_sphere(.{-6, 1, 0}, 1, *noise_material);
    earth_material:   Lambertian = make_lambertian(*earth_texture);
    sphere_earth:         Sphere = make_sphere(.{-3, 1, 0}, 1, *earth_material);
    glass_material:   Dielectric = make_dielectric(1.5);
    bubble_material:  Dielectric = make_dielectric(1.0 / 1.5);
    sphere_glass:         Sphere = make_sphere(.{0, 1, 0}, 1, *glass_material);
    sphere_bubble:        Sphere = make_sphere(.{0, 1, 0}, 0.8, *bubble_material);
    polished_material:     Metal = make_metal(.{0.8, 0.8, 0.9}, 0.0);
    sphere_polished:      Sphere = make_sphere(.{3, 1, 0}, 1, *polished_material);
    fuzzy_material:        Metal = make_metal(.{0.8, 0.6, 0.2}, 0.3);
    sphere_fuzzy:         Sphere = make_sphere(.{6, 1, 0}, 1, *fuzzy_material);

    hittable_list_add(*world, *sphere_noise);
    hittable_list_add(*world, *sphere_earth);
    hittable_list_add(*world, *sphere_glass);
    hittable_list_add(*world, *sphere_bubble);
    hittable_list_add(*world, *sphere_polished);
    hittable_list_add(*world, *sphere_fuzzy);

    // Front row, left to right: checker texture, moving (motion blur), solid color
    ball_checker: Checker_Texture = make_checker_texture(0.2, Color.{0.1, 0.1, 0.5}, Color.{0.9, 0.9, 0.9});
    ball_material:     Lambertian = make_lambertian(*ball_checker);
    sphere_checker:        Sphere = make_sphere(.{-3, 0.6, 3.5}, 0.6, *ball_material);
    moving_material:   Lambertian = make_lambertian(.{0.9, 0.5, 0.1});
    sphere_moving:         Sphere = make_sphere(.{0, 0.6, 3.5}, .{0, 1.1, 3.5}, 0.6, *moving_material);
    solid_material:    Lambertian = make_lambertian(.{0.7, 0.3, 0.5});
    sphere_solid:          Sphere = make_sphere(.{3, 0.6, 3.5}, 0.6, *solid_material);

    hittable_list_add(*world, *sphere_checker);
    hittable_list_add(*world, *sphere_moving);
    hittable_list_add(*world, *sphere_solid);

    // Flat shapes lying on the floor, left to right: triangle, ellipse, ring
    triangle_material: Lambertian = make_lambertian(.{0.9, 0.7, 0.1});
    ellipse_material:  Lambertian = make_lambertian(.{0.1, 0.7, 0.7});
    ring_material:     Lambertian = make_lambertian(.{0.5, 0.2, 0.7});
    triangle_shape:      Triangle = make_triangle(.{-4.5, 0.01, 7}, .{2.2, 0, 0}, .{1.1, 0, -2.2}, *triangle_material);
    ellipse_shape:        Ellipse = make_ellipse(.{0, 0.01, 6}, .{1.5, 0, 0}, .{0, 0, -1}, *ellipse_material);
    ring_shape:           Annulus = make_annulus(.{3.2, 0.01, 6}, .{1.2, 0, 0}, .{0, 0, -1.2}, 0.5, *ring_material);

    hittable_list_add(*world, *triangle_shape);
    hittable_list_add(*world, *ellipse_shape);
    hittable_list_add(*world, *ring_shape);

    // Two glowing balls ending the front row on both sides
    light_material_red:  Diffuse_Light = make_diffuse_light(.{5, 0, 0});
    light_material_blue: Diffuse_Light = make_diffuse_light(.{0, 0, 5});
    sphere_light_left:          Sphere = make_sphere(.{-6, 0.6, 3.5}, 0.6, *light_material_red);
    sphere_light_right:         Sphere = make_sphere(.{ 6, 0.6, 3.5}, 0.6, *light_material_blue);

    hittable_list_add(*world, *sphere_light_left);
    hittable_list_add(*world, *sphere_light_right);

    // Bounding volume hierarchy over the whole world
    world_bvh: BVH_Node = make_bvh_node(world);

    // Rendering
    camera: Camera = make_camera(
        aspect_ratio      = 16.0 / 9.0,
        image_width       = IMAGE_WIDTH,
        samples_per_pixel = SAMPLES_PER_PIXEL,
        max_depth         = MAX_DEPTH,
        background_color  = .{0.1, 0.1, 0.1},
        vertical_fov      = 35,
        look_from         = .{0, 3.5, 16},
        look_at           = .{0, 1, 0},
        view_up           = .{0, 1, 0},
        defocus_angle     = 0.3,
        focus_distance    = 15
    );
    run_viewer(*camera, *world_bvh);
}
