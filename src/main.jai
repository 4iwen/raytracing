#import "Basic";
#import "Command_Line";
#import "File";
#import "Flat_Pool";
#import "Math";
#import "Random";
#import "System";

#load "math/utilities.jai";
#load "hittables/hittable.jai";
#load "hittables/sphere.jai";
#load "hittables/planar_primitive.jai";
#load "hittables/quad.jai";
#load "hittables/triangle.jai";
#load "hittables/ellipse.jai";
#load "hittables/annulus.jai";
#load "hittables/hittable_list.jai";
#load "hittables/bvh.jai";
#load "render/camera.jai";
#load "viewer/viewer.jai";
#load "scenes.jai";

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
