AABB :: struct {
    x: Interval;
    y: Interval;
    z: Interval;

    #overlay (x) axis_interval: [3] Interval;
}

AABB_EMPTY:    AABB : .{  INTERVAL_EMPTY,    INTERVAL_EMPTY,    INTERVAL_EMPTY};
AABB_UNIVERSE: AABB : .{INTERVAL_UNIVERSE, INTERVAL_UNIVERSE, INTERVAL_UNIVERSE};

make_aabb :: (
    x: Interval,
    y: Interval,
    z: Interval
) -> AABB {
    aabb: AABB;
    aabb.x = x;
    aabb.y = y;
    aabb.z = z;
    return aabb;
}

// Treat the two points a and b as extrema for the bounding box, so we don't require a
// particular minimum/maximum coordinate order.
make_aabb :: (
    a: Point3,
    b: Point3
) -> AABB {
    aabb: AABB;
    aabb.x = ifx a.x <= b.x then make_interval(a.x, b.x) else make_interval(b.x, a.x);
    aabb.y = ifx a.y <= b.y then make_interval(a.y, b.y) else make_interval(b.y, a.y);
    aabb.z = ifx a.z <= b.z then make_interval(a.z, b.z) else make_interval(b.z, a.z);
    return aabb;
}

// Create the box tightly enclosing the two input boxes.
make_aabb :: (
    a: AABB,
    b: AABB
) -> AABB {
    aabb: AABB;
    aabb.x = make_interval(a.x, b.x);
    aabb.y = make_interval(a.y, b.y);
    aabb.z = make_interval(a.z, b.z);
    return aabb;
}

aabb_hit :: (
    aabb:         AABB,
    ray:          Ray,
    ray_t:        Interval
) -> bool {
    ray_t_copy: Interval = ray_t;

    for axis: 0..2 {
        axis_interval:    Interval = aabb.axis_interval[axis];
        inverse_direction: float32  = 1.0 / ray.direction.component[axis];

        t0: float32 = (axis_interval.min - ray.origin.component[axis]) * inverse_direction;
        t1: float32 = (axis_interval.max - ray.origin.component[axis]) * inverse_direction;

        if t0 < t1 {
            if t0 > ray_t_copy.min then ray_t_copy.min = t0;
            if t1 < ray_t_copy.max then ray_t_copy.max = t1;
        } else {
            if t1 > ray_t_copy.min then ray_t_copy.min = t1;
            if t0 < ray_t_copy.max then ray_t_copy.max = t0;
        }

        if ray_t_copy.max <= ray_t_copy.min {
            return false;
        }
    }

    return true;
}

// Returns the index of the longest axis of the bounding box, where 0 is x, 1 is y and 2 is z.
aabb_longest_axis :: (
    aabb: AABB
) -> s64 {
    if interval_size(aabb.x) > interval_size(aabb.y) {
        return ifx interval_size(aabb.x) > interval_size(aabb.z) then 0 else 2;
    } else {
        return ifx interval_size(aabb.y) > interval_size(aabb.z) then 1 else 2;
    }
}
