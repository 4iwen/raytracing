#import "Basic";
#import "Math";

// Default interval is empty.
Interval :: struct {
    min: float32 =  FLOAT32_INFINITY;
    max: float32 = -FLOAT32_INFINITY;
}

INTERVAL_EMPTY:    Interval : .{ FLOAT32_INFINITY, -FLOAT32_INFINITY};
INTERVAL_UNIVERSE: Interval : .{-FLOAT32_INFINITY,  FLOAT32_INFINITY};

make_interval :: (
    minimum: float32,
    maximum: float32
) -> Interval {
    return Interval.{minimum, maximum};
}

// Create the interval tightly enclosing the two input intervals.
make_interval :: (
    interval_a: Interval,
    interval_b: Interval
) -> Interval {
    return make_interval(min(interval_a.min, interval_b.min), max(interval_a.max, interval_b.max));
}

interval_size :: (
    interval: Interval
) -> float32 {
    return interval.max - interval.min;
}

interval_contains :: (
    interval: Interval,
    value:    float32
) -> bool {
    return interval.min <= value && value <= interval.max;
}

interval_surrounds :: (
    interval: Interval,
    value:    float32
) -> bool {
    return interval.min < value && value < interval.max;
}

interval_clamp :: (
    interval: Interval,
    value:    float32
) -> float32 {
    if value < interval.min then return interval.min;
    if value > interval.max then return interval.max;
    return value;
}

interval_expand :: (
    interval: Interval,
    delta:    float32
) -> Interval {
    padding: float32 = delta / 2;
    return make_interval(interval.min - padding, interval.max + padding);
}
