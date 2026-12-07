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

    pad_to_minimums(*aabb);

    return aabb;
}

// Treat the two points corner_a and corner_b as extrema for the bounding box, so we don't require
// a particular minimum/maximum coordinate order.
make_aabb :: (
    corner_a: Point3,
    corner_b: Point3
) -> AABB {
    aabb: AABB;
    aabb.x = ifx corner_a.x <= corner_b.x then make_interval(corner_a.x, corner_b.x) else make_interval(corner_b.x, corner_a.x);
    aabb.y = ifx corner_a.y <= corner_b.y then make_interval(corner_a.y, corner_b.y) else make_interval(corner_b.y, corner_a.y);
    aabb.z = ifx corner_a.z <= corner_b.z then make_interval(corner_a.z, corner_b.z) else make_interval(corner_b.z, corner_a.z);

    pad_to_minimums(*aabb);

    return aabb;
}

// Create the box tightly enclosing the two input boxes.
make_aabb :: (
    box_a: AABB,
    box_b: AABB
) -> AABB {
    aabb: AABB;
    aabb.x = make_interval(box_a.x, box_b.x);
    aabb.y = make_interval(box_a.y, box_b.y);
    aabb.z = make_interval(box_a.z, box_b.z);
    return aabb;
}

aabb_hit :: (
    aabb:  AABB,
    ray:   Ray,
    ray_t: Interval
) -> bool {
    ray_t_narrowed: Interval = ray_t;

    for axis: 0..2 {
        axis_interval:     Interval = aabb.axis_interval[axis];
        inverse_direction: float32  = 1.0 / ray.direction.component[axis];

        t_at_axis_min: float32 = (axis_interval.min - ray.origin.component[axis]) * inverse_direction;
        t_at_axis_max: float32 = (axis_interval.max - ray.origin.component[axis]) * inverse_direction;

        if t_at_axis_min < t_at_axis_max {
            if t_at_axis_min > ray_t_narrowed.min then ray_t_narrowed.min = t_at_axis_min;
            if t_at_axis_max < ray_t_narrowed.max then ray_t_narrowed.max = t_at_axis_max;
        } else {
            if t_at_axis_max > ray_t_narrowed.min then ray_t_narrowed.min = t_at_axis_max;
            if t_at_axis_min < ray_t_narrowed.max then ray_t_narrowed.max = t_at_axis_min;
        }

        if ray_t_narrowed.max <= ray_t_narrowed.min {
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

#scope_file

// Adjust the AABB so that no side is narrower than some delta, padding if necessary.
pad_to_minimums :: (aabb: *AABB) {
    delta: float32 = 0.0001;
    if interval_size(aabb.x) < delta then aabb.x = interval_expand(aabb.x, delta);
    if interval_size(aabb.y) < delta then aabb.y = interval_expand(aabb.y, delta);
    if interval_size(aabb.z) < delta then aabb.z = interval_expand(aabb.z, delta);
}
