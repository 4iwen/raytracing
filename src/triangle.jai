#import "Basic";
#import "Math";

// A triangle with one vertex at "corner" and the other two at corner + edge_u and corner + edge_v.
Triangle :: struct {
    #as using planar: Planar_Primitive;
    planar.type = Triangle;
}

make_triangle :: (
    corner:    Point3,
    edge_u:    Vector3,
    edge_v:    Vector3,
    material: *Material
) -> Triangle {
    triangle: Triangle;
    planar_primitive_initialize(*triangle, corner, edge_u, edge_v, material);

    set_bounding_box(*triangle);

    return triangle;
}

triangle_hit :: (
    triangle: *Triangle,
    ray:       Ray,
    ray_t:     Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    did_hit, t, alpha, beta := planar_primitive_hit_plane(triangle, ray, ray_t);
    if !did_hit {
        return false, record;
    }

    // Inside the triangle when both coordinates are positive and together stay below one.
    if alpha < 0 || beta < 0 || alpha + beta > 1 {
        return false, record;
    }

    return true, planar_primitive_make_record(triangle, ray, t, alpha, beta, Vector2.{alpha, beta});
}

#scope_file

// The box of the parallelogram the triangle is half of.
set_bounding_box :: (triangle: *Triangle) {
    box_diagonal_1: AABB = make_aabb(triangle.origin, triangle.origin + triangle.edge_u + triangle.edge_v);
    box_diagonal_2: AABB = make_aabb(triangle.origin + triangle.edge_u, triangle.origin + triangle.edge_v);
    triangle.bounding_box = make_aabb(box_diagonal_1, box_diagonal_2);
}
