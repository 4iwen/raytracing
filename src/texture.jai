#import "Basic";
#import "Math";

#load "image.jai";
#load "perlin.jai";

// Base for everything that can give a color at a surface point.
Texture :: struct {
    type: Type;
}

texture_get_value :: (
    texture: *Texture,
    uv:       Vector2,
    position: Point3
) -> Color {
    if texture.type == {
        case Solid_Color_Texture;
            return solid_color_texture_get_value(cast(*Solid_Color_Texture) texture, uv, position);
        case Checker_Texture;
            return checker_texture_get_value(cast(*Checker_Texture) texture, uv, position);
        case Image_Texture;
            return image_texture_get_value(cast(*Image_Texture) texture, uv, position);
        case Noise_Texture;
            return noise_texture_get_value(cast(*Noise_Texture) texture, uv, position);
        case;
            assert(false, "texture_get_value: unknown Texture type %", texture.type);
    }

    return Color.{0, 0, 0};
}

Solid_Color_Texture :: struct {
    #as using base: Texture;
    base.type = Solid_Color_Texture;

    albedo: Color;
}

make_solid_color_texture :: (
    albedo: Color
) -> Solid_Color_Texture {
    texture: Solid_Color_Texture;
    texture.albedo = albedo;
    return texture;
}

make_solid_color_texture :: (
    red:   float32,
    green: float32,
    blue:  float32
) -> Solid_Color_Texture {
    return make_solid_color_texture(Color.{red, green, blue});
}

// A three-dimensional checker pattern, driven only by the position in space.
Checker_Texture :: struct {
    #as using base: Texture;
    base.type = Checker_Texture;

    inverse_scale: float32;
    even:         *Texture;
    odd:          *Texture;
}

make_checker_texture :: (
    scale: float32,
    even: *Texture,
    odd:  *Texture
) -> Checker_Texture {
    checker_texture: Checker_Texture;
    checker_texture.inverse_scale = 1.0 / scale;
    checker_texture.even          = even;
    checker_texture.odd           = odd;
    return checker_texture;
}

make_checker_texture :: (
    scale:      float32,
    even_color: Color,
    odd_color:  Color
) -> Checker_Texture {
    even  := New(Solid_Color_Texture);
    odd   := New(Solid_Color_Texture);
    even.* = make_solid_color_texture(even_color);
    odd.*  = make_solid_color_texture(odd_color);
    return make_checker_texture(scale, even, odd);
}

Image_Texture :: struct {
    #as using base: Texture;
    base.type = Image_Texture;

    image: Image;
}

make_image_texture :: (
    filename: string
) -> Image_Texture {
    image_texture: Image_Texture;
    image_texture.image = make_image(filename);
    return image_texture;
}

Noise_Texture :: struct {
    #as using base: Texture;
    base.type = Noise_Texture;

    noise: Perlin_Noise;
    scale: float32;
}

make_noise_texture :: (
    scale: float32 = 1.0
) -> Noise_Texture {
    noise_texture: Noise_Texture;
    noise_texture.noise = make_perlin_noise();
    noise_texture.scale = scale;
    return noise_texture;
}

#scope_file

solid_color_texture_get_value :: (
    solid_color_texture: *Solid_Color_Texture,
    uv:                   Vector2,
    position:             Point3
) -> Color {
    return solid_color_texture.albedo;
}

checker_texture_get_value :: (
    checker_texture: *Checker_Texture,
    uv:               Vector2,
    position:         Point3
) -> Color {
    x_integer: s64 = cast(s64) floor(checker_texture.inverse_scale * position.x);
    y_integer: s64 = cast(s64) floor(checker_texture.inverse_scale * position.y);
    z_integer: s64 = cast(s64) floor(checker_texture.inverse_scale * position.z);

    is_even: bool = (x_integer + y_integer + z_integer) % 2 == 0;

    return texture_get_value(ifx is_even then checker_texture.even else checker_texture.odd, uv, position);
}

image_texture_get_value :: (
    image_texture: *Image_Texture,
    uv:             Vector2,
    position:       Point3
) -> Color {
    // Clamp input texture coordinates to [0, 1] x [1, 0].
    unit_interval: Interval = make_interval(0, 1);
    u: float32 = interval_clamp(unit_interval, uv.x);
    v: float32 = 1.0 - interval_clamp(unit_interval, uv.y); // Flip V to image coordinates

    pixel_column: s64 = cast(s64) (u * image_texture.image.width);
    pixel_row:    s64 = cast(s64) (v * image_texture.image.height);

    return image_get_pixel(*image_texture.image, pixel_column, pixel_row);
}

noise_texture_get_value :: (
    noise_texture: *Noise_Texture,
    uv:             Vector2,
    position:       Point3
) -> Color {
    using noise_texture;
    return Color.{1, 1, 1} * (1.0 + perlin_noise_get_noise(*noise, scale * position)) / 2;
    // return Color.{1, 1, 1} * perlin_noise_get_turbulence(*noise, position, 7);
    // return Color.{0.5, 0.5, 0.5} * (1 + sin(scale * position.z + 10 * perlin_noise_get_turbulence(*noise, position, 7)));
}
