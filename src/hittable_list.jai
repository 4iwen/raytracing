Hittable_List :: struct {
    #as using base: Hittable;
    base.type = Hittable_List;

    objects: [..] *Hittable;
}

hittable_list_add :: (list: *Hittable_List, object: *Hittable) {
    array_add(*list.objects, object);
}

hittable_list_clear :: (list: *Hittable_List) {
    array_reset_keeping_memory(*list.objects);
}

hittable_list_hit :: (
    list:     *Hittable_List,
    ray:       Ray,
    ray_t_min: float32,
    ray_t_max: float32
) -> bool, Hit_Record {
    closest_record: Hit_Record;
    hit_anything:      bool = false;
    closest_so_far: float32 = ray_t_max;

    for list.objects {
        did_hit, temp_record := hit(it, ray, ray_t_min, closest_so_far);
        if did_hit {
            hit_anything   = true;
            closest_so_far = temp_record.t;
            closest_record = temp_record;
        }
    }

    return hit_anything, closest_record;
}
