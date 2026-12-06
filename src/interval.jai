// Default interval is empty.
Interval :: struct {
    min: float32 =  FLOAT32_INFINITY;
    max: float32 = -FLOAT32_INFINITY;
}

INTERVAL_EMPTY:    Interval : .{ FLOAT32_INFINITY, -FLOAT32_INFINITY};
INTERVAL_UNIVERSE: Interval : .{-FLOAT32_INFINITY,  FLOAT32_INFINITY};

make_interval :: (
    min: float32,
    max: float32
) -> Interval {
    return Interval.{min, max};
}

// Create the interval tightly enclosing the two input intervals.
make_interval :: (
    a: Interval,
    b: Interval
) -> Interval {
    return make_interval(min(a.min, b.min), max(a.max, b.max));
}

interval_size :: (
    interval: Interval
) -> float32 {
    return interval.max - interval.min;
}

interval_contains :: (
    interval: Interval,
    what:     float32
) -> bool {
    return interval.min <= what && what <= interval.max;
}

interval_surrounds :: (
    interval: Interval,
    what:     float32
) -> bool {
    return interval.min < what && what < interval.max;
}

interval_clamp :: (
    interval: Interval,
    what:     float32
) -> float32 {
    if what < interval.min then return interval.min;
    if what > interval.max then return interval.max;
    return what;
}

interval_expand :: (
    interval: Interval,
    delta:    float32
) -> Interval {
    padding: float32 = delta / 2;
    return make_interval(interval.min - padding, interval.max + padding);
}
