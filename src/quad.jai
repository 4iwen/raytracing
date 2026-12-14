#import "Basic";
#import "Math";

Quad :: struct {
    #as using planar: Planar_Primitive;
    planar.type = Quad;
}

make_quad :: (
    corner:    Point3,
    edge_u:    Vector3,
    edge_v:    Vector3,
    material: *Material
) -> Quad {
    quad: Quad;
    planar_primitive_initialize(*quad, corner, edge_u, edge_v, material);

    set_bounding_box(*quad);

    return quad;
}

quad_hit :: (
    quad:  *Quad,
    ray:    Ray,
    ray_t:  Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    did_hit, t, alpha, beta := planar_primitive_hit_plane(quad, ray, ray_t);
    if !did_hit {
        return false, record;
    }

    // Determine if the hit point lies within the planar shape using its plane coordinates.
    is_inside, uv := is_interior(alpha, beta);
    if !is_inside {
        return false, record;
    }

    // Ray hits the 2D shape; build the hit record and return true.
    return true, planar_primitive_make_record(quad, ray, t, alpha, beta, uv);
}

#scope_file

// Given the hit point in plane coordinates, return false if it is outside the primitive, otherwise
// return true and the UV coordinates of the point.
is_interior :: (
    alpha: float32,
    beta:  float32
) -> bool, Vector2 {
    unit_interval: Interval = make_interval(0, 1);

    if !interval_contains(unit_interval, alpha) || !interval_contains(unit_interval, beta) {
        return false, Vector2.{0, 0};
    }

    return true, Vector2.{alpha, beta};
}

set_bounding_box :: (quad: *Quad) {
    box_diagonal_1: AABB = make_aabb(quad.origin, quad.origin + quad.edge_u + quad.edge_v);
    box_diagonal_2: AABB = make_aabb(quad.origin + quad.edge_u, quad.origin + quad.edge_v);
    quad.bounding_box    = make_aabb(box_diagonal_1, box_diagonal_2);
}
