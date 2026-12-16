#scope_file

#import "Basic";
#import "Compiler";
#import "File";

build :: () {
    // This workspace only runs the build script, it does not produce an executable.
    set_build_options_dc(.{do_output = false});

    ok, workspace := setup_workspace("Raytracing", "raytracing", .EXECUTABLE);
    if !ok then return;

    add_build_file(tprint("%/src/main.jai", #filepath), workspace);
}

setup_workspace :: (
    workspace_name:  string,
    executable_name: string,
    output_type:     Build_Options.Output_Type
) -> bool, Workspace {
    workspace := compiler_create_workspace(workspace_name);
    if !workspace then return false, 0;

    build_options := get_build_options(workspace);
    copy_commonly_propagated_fields(get_build_options(), *build_options);
    build_options.output_executable_name = executable_name;
    output_path := tprint("%/bin", #filepath);
    make_directory_if_it_does_not_exist(output_path);
    build_options.output_path = output_path;
    build_options.output_type = output_type;

    is_debug := false;
    for get_build_options().compile_time_command_line {
        if it == "debug" then is_debug = true;
    }
    set_optimization(*build_options, ifx is_debug then .DEBUG else .VERY_OPTIMIZED);
    set_build_options(build_options, workspace);

    return true, workspace;
}

#run build();
