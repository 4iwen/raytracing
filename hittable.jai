Hit_Record :: struct {
    position:   Point3;
    normal:     Vector3;
    t:          float32;
    front_face: bool;
}

// Sets the hit record normal vector.
// Parameter "outward_normal" is assumed to be a unit vector.
set_face_normal :: (record: *Hit_Record, ray: Ray, outward_normal_unit: Vector3) {
    record.front_face = dot(ray.direction, outward_normal_unit) < 0;
    record.normal     = ifx record.front_face then outward_normal_unit else -outward_normal_unit;
}

// Base for everything a ray can hit.
Hittable :: struct {
    type: Type;
}

hit :: (
    hittable: *Hittable,
    ray:       Ray,
    ray_t_min: float32,
    ray_t_max: float32
) -> bool, Hit_Record {
    did_hit: bool;
    record:  Hit_Record;

    if hittable.type == {
        case Hittable_List;
            did_hit, record = hittable_list_hit(cast(*Hittable_List) hittable, ray, ray_t_min, ray_t_max);
        case Sphere; 
            did_hit, record = sphere_hit(cast(*Sphere) hittable, ray, ray_t_min, ray_t_max);
        case;
            assert(false, "hit: unknown Hittable type %", hittable.type);
    }

    return did_hit, record;
}
