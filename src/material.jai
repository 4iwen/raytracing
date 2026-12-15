#import "Basic";
#import "Math";
#import "Random";

#load "texture.jai";

Material :: struct {
    type: Type;
}

material_scatter :: (
    material: *Material,
    ray_in:    Ray,
    record:    Hit_Record
) -> bool, Color, Ray {
    did_scatter: bool;
    attenuation: Color;
    scattered:   Ray;

    if material.type == {
        case Lambertian;
            did_scatter, attenuation, scattered = scatter(cast(*Lambertian) material, ray_in, record);
        case Metal;
            did_scatter, attenuation, scattered = scatter(cast(*Metal) material, ray_in, record);
        case Dielectric;
            did_scatter, attenuation, scattered = scatter(cast(*Dielectric) material, ray_in, record);
        case Diffuse_Light;
            // Does not scatter.
        case;
            assert(false, "Unknown Material type %", material.type);
    }

    return did_scatter, attenuation, scattered;
}

material_emit :: (
    material: *Material,
    uv:        Vector2,
    position:  Point3
) -> Color {
    if material.type == {
        case Lambertian;
            // Does not emit.
        case Metal;
            // Does not emit.
        case Dielectric;
            // Does not emit.
        case Diffuse_Light;
            return emit(cast(*Diffuse_Light) material, uv, position);
        case;
            assert(false, "Unknown Material type %", material.type);
    }

    return Color.{0, 0, 0};
}

Lambertian :: struct {
    #as using base: Material;
    base.type = Lambertian;

    texture: *Texture;
}

make_lambertian :: (
    albedo: Color
) -> Lambertian {
    texture  := New(Solid_Color_Texture);
    texture.* = make_solid_color_texture(albedo);
    return make_lambertian(texture);
}

make_lambertian :: (
    texture: *Texture
) -> Lambertian {
    lambertian: Lambertian;
    lambertian.texture = texture;
    return lambertian;
}

Metal :: struct {
    #as using base: Material;
    base.type = Metal;

    albedo: Color;
    fuzz:   float32;
}

make_metal :: (
    albedo: Color,
    fuzz:   float32
) -> Metal {
    metal: Metal;
    metal.albedo = albedo;
    metal.fuzz   = ifx fuzz < 1 then fuzz else 1;
    return metal;
}

Dielectric :: struct {
    #as using base: Material;
    base.type = Dielectric;

    // Refractive index in vacuum or air, or the ratio of the material's refractive index over
    // the refractive index of the enclosing media
    refraction_index: float32;
}

make_dielectric :: (
    refraction_index: float32
) -> Dielectric {
    dielectric: Dielectric;
    dielectric.refraction_index = refraction_index;
    return dielectric;
}

Diffuse_Light :: struct {
    #as using base: Material;
    base.type = Diffuse_Light;

    texture: *Texture;
}

make_diffuse_light :: (
    emit: Color
) -> Diffuse_Light {
    texture  := New(Solid_Color_Texture);
    texture.* = make_solid_color_texture(emit);
    return make_diffuse_light(texture);
}

make_diffuse_light :: (
    texture: *Texture
) -> Diffuse_Light {
    diffuse_light: Diffuse_Light;
    diffuse_light.texture = texture;
    return diffuse_light;
}

#scope_file

emit :: (
    diffuse_light: *Diffuse_Light,
    uv:             Vector2,
    position:       Point3
) -> Color {
    return texture_get_value(diffuse_light.texture, uv, position);
}

scatter :: (
    lambertian: *Lambertian,
    ray_in:      Ray,
    record:      Hit_Record
) -> bool, Color, Ray {
    scatter_direction: Vector3 = record.normal + random_vector3_unit();

    // Catch degenerate scatter direction.
    if vector3_near_zero(scatter_direction) {
        scatter_direction = record.normal;
    }
    scattered:     Ray = make_ray(record.position, scatter_direction, ray_in.time);
    attenuation: Color = texture_get_value(lambertian.texture, record.uv, record.position);

    return true, attenuation, scattered;
}

scatter :: (
    metal: *Metal,
    ray_in: Ray,
    record: Hit_Record
) -> bool, Color, Ray {
    reflected: Vector3 = reflect(ray_in.direction, record.normal);
    reflected          = normalize(reflected) + (metal.fuzz * random_vector3_unit());
    scattered:     Ray = make_ray(record.position, reflected, ray_in.time);

    // Rays scattered below the surface are absorbed.
    return dot(scattered.direction, record.normal) > 0, metal.albedo, scattered;
}

scatter :: (
    dielectric: *Dielectric,
    ray_in:      Ray,
    record:      Hit_Record
) -> bool, Color, Ray {
    attenuation: Color = .{1.0, 1.0, 1.0};

    refraction_ratio: float32;
    if record.front_face {
        refraction_ratio = 1.0 / dielectric.refraction_index;
    } else {
        refraction_ratio = dielectric.refraction_index;
    }

    unit_direction: Vector3 = normalize(ray_in.direction);
    cos_theta:      float32 = min(dot(-unit_direction, record.normal), 1.0);
    sin_theta:      float32 = sqrt(1.0 - cos_theta * cos_theta);

    // Snell's law has no solution when the ray is too glancing, so the ray must reflect.
    cannot_refract: bool = refraction_ratio * sin_theta > 1.0;
    direction: Vector3;
    if cannot_refract || schlick_reflectance(cos_theta, refraction_ratio) > random_get_zero_to_one_open() {
        direction = reflect(unit_direction, record.normal);
    } else {
        direction = refract(unit_direction, record.normal, refraction_ratio);
    }

    scattered: Ray = make_ray(record.position, direction, ray_in.time);

    return true, attenuation, scattered;
}

// Use Schlick's approximation for reflectance.
schlick_reflectance :: (
    cosine:           float32,
    refraction_ratio: float32
) -> float32 {
    r0: float32 = (1 - refraction_ratio) / (1 + refraction_ratio);
    r0          = r0 * r0;
    return r0 + (1 - r0) * pow(1 - cosine, 5);
}
