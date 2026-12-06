#import "Math";

// A point moving in a straight line: at time 0 it is at start, at time 1 it is at start + displacement.
Linear_Motion :: struct {
    start:        Point3;
    displacement: Vector3;
}

// Returns the position at the given time.
linear_motion_at :: (
    motion: Linear_Motion,
    time:   float32
) -> Point3 {
    return motion.start + time * motion.displacement;
}
