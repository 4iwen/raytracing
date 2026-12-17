#import "Basic";
#import "Math";

// A ring: an ellipse around "center" with an elliptical hole. The two axis vectors are the half-axes
// of the outer edge, and inner_radius is the size of the hole as a fraction of that, from 0 to 1.
Annulus :: struct {
    #as using planar: Planar_Primitive;
    planar.type = Annulus;

    inner_radius: float32;
}

make_annulus :: (
    center:       Point3,
    axis_u:       Vector3,
    axis_v:       Vector3,
    inner_radius: float32,
    material:    *Material
) -> Annulus {
    assert(inner_radius >= 0 && inner_radius < 1, "inner_radius must be in the range [0, 1)");

    annulus: Annulus;
    planar_primitive_initialize(*annulus, center, axis_u, axis_v, material);
    annulus.inner_radius = inner_radius;

    set_bounding_box(*annulus);

    return annulus;
}

annulus_hit :: (
    annulus: *Annulus,
    ray:      Ray,
    ray_t:    Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    did_hit, t, alpha, beta := planar_primitive_hit_plane(annulus, ray, ray_t);
    if !did_hit {
        return false, record;
    }

    // Distance from the center, where 1 is the outer edge.
    center_distance: float32 = sqrt(alpha * alpha + beta * beta);
    if center_distance < annulus.inner_radius || center_distance > 1 {
        return false, record;
    }

    // Map alpha and beta from [-1, 1] to the UV range [0, 1].
    uv: Vector2 = .{alpha / 2 + 0.5, beta / 2 + 0.5};
    return true, planar_primitive_make_record(annulus, ray, t, alpha, beta, uv);
}

#scope_file

// The box of the parallelogram that surrounds the outer edge.
set_bounding_box :: (annulus: *Annulus) {
    box_diagonal_1: AABB = make_aabb(
        annulus.origin - annulus.edge_u - annulus.edge_v,
        annulus.origin + annulus.edge_u + annulus.edge_v
    );
    box_diagonal_2: AABB = make_aabb(
        annulus.origin - annulus.edge_u + annulus.edge_v,
        annulus.origin + annulus.edge_u - annulus.edge_v
    );
    annulus.bounding_box = make_aabb(box_diagonal_1, box_diagonal_2);
}
