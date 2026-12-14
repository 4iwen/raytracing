#import "Basic";
#import "Math";

// An ellipse around "center". The two axis vectors run from the center to the edge of the ellipse,
// so they are its half-axes. Equal, perpendicular axes make a circle.
Ellipse :: struct {
    #as using planar: Planar_Primitive;
    planar.type = Ellipse;
}

make_ellipse :: (
    center:    Point3,
    axis_u:    Vector3,
    axis_v:    Vector3,
    material: *Material
) -> Ellipse {
    ellipse: Ellipse;
    planar_primitive_initialize(*ellipse, center, axis_u, axis_v, material);

    set_bounding_box(*ellipse);

    return ellipse;
}

ellipse_hit :: (
    ellipse: *Ellipse,
    ray:      Ray,
    ray_t:    Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    did_hit, t, alpha, beta := planar_primitive_hit_plane(ellipse, ray, ray_t);
    if !did_hit {
        return false, record;
    }

    // Here alpha and beta run from -1 to 1 around the center, so the ellipse is the unit circle.
    if alpha * alpha + beta * beta > 1 {
        return false, record;
    }

    // Map alpha and beta from [-1, 1] to the UV range [0, 1].
    uv: Vector2 = .{alpha / 2 + 0.5, beta / 2 + 0.5};
    return true, planar_primitive_make_record(ellipse, ray, t, alpha, beta, uv);
}

#scope_file

// The box of the parallelogram that surrounds the ellipse.
set_bounding_box :: (ellipse: *Ellipse) {
    box_diagonal_1: AABB = make_aabb(
        ellipse.origin - ellipse.edge_u - ellipse.edge_v,
        ellipse.origin + ellipse.edge_u + ellipse.edge_v
    );
    box_diagonal_2: AABB = make_aabb(
        ellipse.origin - ellipse.edge_u + ellipse.edge_v,
        ellipse.origin + ellipse.edge_u - ellipse.edge_v
    );
    ellipse.bounding_box = make_aabb(box_diagonal_1, box_diagonal_2);
}
