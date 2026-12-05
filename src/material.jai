Material :: struct {
    type: Type;
}

scatter :: (
    material: *Material,
    ray_in:    Ray,
    record:    Hit_Record
) -> bool, Color, Ray {
    did_scatter: bool;
    attenuation: Color;
    scattered:   Ray;

    if material.type == {
        case Lambertian;
            did_scatter, attenuation, scattered = lambertian_scatter(cast(*Lambertian) material, ray_in, record);
        case Metal;
            did_scatter, attenuation, scattered = metal_scatter(cast(*Metal) material, ray_in, record);
    }

    return did_scatter, attenuation, scattered;
}

Lambertian :: struct {
    using #as base: Material;
    base.type = Lambertian;

    albedo: Color;
}

make_lambertian :: (
    albedo: Color
) -> Lambertian {
    lambertian: Lambertian;
    lambertian.albedo = albedo;
    return lambertian;
}

lambertian_scatter :: (
    lambertian: *Lambertian,
    ray_in:      Ray,
    record:      Hit_Record
) -> bool, Color, Ray {
    scatter_direction: Vector3 = record.normal + random_unit_vector();

    // Catch degenerate scatter direction
    if vector3_near_zero(scatter_direction) {
        scatter_direction = record.normal;
    }
    scattered: Ray = .{record.position, scatter_direction};

    return true, lambertian.albedo, scattered;
}

Metal :: struct {
    using #as base: Material;
    base.type = Metal;

    albedo: Color;
}

make_metal :: (
    albedo: Color
) -> Metal {
    metal: Metal;
    metal.albedo = albedo;
    return metal;
}

metal_scatter :: (
    metal: *Metal,
    ray_in: Ray,
    record: Hit_Record
) -> bool, Color, Ray {
    reflected: Vector3 = reflect(ray_in.direction, record.normal);
    scattered:     Ray = .{record.position, reflected};

    return true, metal.albedo, scattered;
}
