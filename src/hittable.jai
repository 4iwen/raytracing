#import "Basic";
#import "Math";

#load "aabb.jai";

Hit_Record :: struct {
    position:   Point3;
    normal:     Vector3;
    material:  *Material;
    t:          float32;
    uv:         Vector2;
    front_face: bool;
}

// Sets the hit record normal vector.
// Parameter "outward_normal_unit" is assumed to be a unit vector.
set_face_normal :: (record: *Hit_Record, ray: Ray, outward_normal_unit: Vector3) {
    record.front_face = dot(ray.direction, outward_normal_unit) < 0;
    record.normal     = ifx record.front_face then outward_normal_unit else -outward_normal_unit;
}

// Base for everything a ray can hit.
Hittable :: struct {
    type:         Type;
    bounding_box: AABB;
}

hittable_hit :: (
    hittable: *Hittable,
    ray:       Ray,
    ray_t:     Interval
) -> bool, Hit_Record {
    did_hit: bool;
    record:  Hit_Record;

    if hittable.type == {
        case Hittable_List;
            did_hit, record = hittable_list_hit(cast(*Hittable_List) hittable, ray, ray_t);
        case Sphere;
            did_hit, record = sphere_hit(cast(*Sphere) hittable, ray, ray_t);
        case Quad;
            did_hit, record = quad_hit(cast(*Quad) hittable, ray, ray_t);
        case Triangle;
            did_hit, record = triangle_hit(cast(*Triangle) hittable, ray, ray_t);
        case Ellipse;
            did_hit, record = ellipse_hit(cast(*Ellipse) hittable, ray, ray_t);
        case Annulus;
            did_hit, record = annulus_hit(cast(*Annulus) hittable, ray, ray_t);
        case BVH_Node;
            did_hit, record = bvh_node_hit(cast(*BVH_Node) hittable, ray, ray_t);
        case;
            assert(false, "Unknown Hittable type %", hittable.type);
    }

    return did_hit, record;
}
