Quad :: struct {
    #as using base: Hittable;
    base.type = Quad;

    corner:        Point3;
    edge_u:        Vector3;
    edge_v:        Vector3;
    material:     *Material;
    normal:        Vector3;
    plane_offset:  float32;
    scaled_normal: Vector3;
}

make_quad :: (
    corner:    Point3,
    edge_u:    Vector3,
    edge_v:    Vector3,
    material: *Material
) -> Quad {
    quad: Quad;
    quad.corner   = corner;
    quad.edge_u   = edge_u;
    quad.edge_v   = edge_v;
    quad.material = material;

    cross_product: Vector3 = cross(quad.edge_u, quad.edge_v);
    assert(length_squared(cross_product) > 0, "edge_u and edge_v must not be parallel");
    quad.normal            = normalize(cross_product);
    quad.plane_offset      = dot(quad.normal, quad.corner);
    quad.scaled_normal     = cross_product / dot(cross_product, cross_product);

    set_bounding_box(*quad);

    return quad;
}

quad_hit :: (
    quad:  *Quad,
    ray:    Ray,
    ray_t:  Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    denominator: float32 = dot(quad.normal, ray.direction);

    // No hit if the ray is parallel to the plane.
    if abs(denominator) < 1.0e-8 {
        return false, record;
    }

    // Return false if the hit point parameter t is outside the ray interval.
    t: float32 = (quad.plane_offset - dot(quad.normal, ray.origin)) / denominator;
    if !interval_contains(ray_t, t) {
        return false, record;
    }

    // Determine if the hit point lies within the planar shape using its plane coordinates.
    intersection:       Point3 = ray_at(ray, t);
    planar_hit_vector: Vector3 = intersection - quad.corner;
    alpha:             float32 = dot(quad.scaled_normal, cross(planar_hit_vector, quad.edge_v));
    beta:              float32 = dot(quad.scaled_normal, cross(quad.edge_u, planar_hit_vector));

    if !is_interior(alpha, beta, *record) {
        return false, record;
    }

    // Ray hits the 2D shape; set the rest of the hit record and return true.
    record.t        = t;
    // Rebuilt from the plane coordinates so the point lies exactly on the quad's plane.
    record.position = quad.corner + alpha * quad.edge_u + beta * quad.edge_v;
    record.material = quad.material;
    set_face_normal(*record, ray, quad.normal);

    return true, record;
}

#scope_file

// Given the hit point in plane coordinates, return false if it is outside the primitive, otherwise
// set the hit record UV coordinates and return true.
is_interior :: (
    alpha:   float32,
    beta:    float32,
    record: *Hit_Record
) -> bool {
    unit_interval: Interval = make_interval(0, 1);

    if !interval_contains(unit_interval, alpha) || !interval_contains(unit_interval, beta) {
        return false;
    }

    record.uv = Vector2.{alpha, beta};
    return true;
}

set_bounding_box :: (quad: *Quad) {
    box_diagonal_1: AABB = make_aabb(quad.corner, quad.corner + quad.edge_u + quad.edge_v);
    box_diagonal_2: AABB = make_aabb(quad.corner + quad.edge_u, quad.corner + quad.edge_v);
    quad.bounding_box    = make_aabb(box_diagonal_1, box_diagonal_2);
}
