Interval :: struct {
    min: float32 =  FLOAT32_INFINITY;
    max: float32 = -FLOAT32_INFINITY;
}

INTERVAL_EMPTY:    Interval : .{FLOAT32_INFINITY, -FLOAT32_INFINITY};
INTERVAL_UNIVERSE: Interval : .{-FLOAT32_INFINITY, FLOAT32_INFINITY};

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
