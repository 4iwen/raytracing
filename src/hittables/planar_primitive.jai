#import "Basic";
#import "Math";

// Base for flat shapes (quads, triangles, ellipses, ...).
Planar_Primitive :: struct {
    #as using base: Hittable;

    origin:         Point3;
    edge_u:        Vector3;
    edge_v:        Vector3;
    material:    *Material;
    normal:        Vector3;
    plane_offset:  float32;
    scaled_normal: Vector3;
}

// Sets everything except the bounding box, which depends on the shape.
planar_primitive_initialize :: (
    primitive: *Planar_Primitive,
    origin:     Point3,
    edge_u:     Vector3,
    edge_v:     Vector3,
    material:  *Material
) {
    primitive.origin   = origin;
    primitive.edge_u   = edge_u;
    primitive.edge_v   = edge_v;
    primitive.material = material;

    cross_product: Vector3 = cross(edge_u, edge_v);
    assert(length_squared(cross_product) > 0, "edge_u and edge_v must not be parallel");
    primitive.normal        = normalize(cross_product);
    primitive.plane_offset  = dot(primitive.normal, origin);
    primitive.scaled_normal = cross_product / dot(cross_product, cross_product);
}

// Finds where the ray crosses the plane of the primitive.
// Returns false if it does not, otherwise the ray parameter t and the plane coordinates alpha and beta.
planar_primitive_hit_plane :: (
    primitive: *Planar_Primitive,
    ray:        Ray,
    ray_t:      Interval
) -> bool, float32, float32, float32 {
    denominator: float32 = dot(primitive.normal, ray.direction);

    // No hit if the ray is parallel to the plane.
    if abs(denominator) < 1.0e-8 {
        return false, 0, 0, 0;
    }

    // Return false if the hit point parameter t is outside the ray interval.
    t: float32 = (primitive.plane_offset - dot(primitive.normal, ray.origin)) / denominator;
    if !interval_contains(ray_t, t) {
        return false, 0, 0, 0;
    }

    intersection:       Point3 = ray_at(ray, t);
    planar_hit_vector: Vector3 = intersection - primitive.origin;
    alpha:             float32 = dot(primitive.scaled_normal, cross(planar_hit_vector, primitive.edge_v));
    beta:              float32 = dot(primitive.scaled_normal, cross(primitive.edge_u, planar_hit_vector));

    return true, t, alpha, beta;
}

// Builds the hit record for a ray that hit the shape at plane coordinates (alpha, beta).
planar_primitive_make_record :: (
    primitive: *Planar_Primitive,
    ray:        Ray,
    t:          float32,
    alpha:      float32,
    beta:       float32,
    uv:         Vector2
) -> Hit_Record {
    record: Hit_Record;
    record.t        = t;
    // Rebuilt from the plane coordinates so the point lies exactly on the plane of the shape.
    record.position = primitive.origin + alpha * primitive.edge_u + beta * primitive.edge_v;
    record.uv       = uv;
    record.material = primitive.material;
    set_face_normal(*record, ray, primitive.normal);
    return record;
}
