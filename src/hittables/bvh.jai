#import "Basic";
#import "Sort";

BVH_Node :: struct {
    #as using base: Hittable;
    base.type = BVH_Node;

    left:  *Hittable;
    right: *Hittable;
}

make_bvh_node :: (
    list: Hittable_List
) -> BVH_Node {
    // There's a subtlety here. The list is copied by value, but a dynamic array only copies its
    // data pointer, so the objects themselves are shared with the original list. This matters
    // once the objects get sorted, because the original list will be reordered too.
    assert(list.objects.count > 0, "A BVH needs at least one object");
    return make_bvh_node(list.objects, 0, list.objects.count);
}

bvh_node_hit :: (
    node:  *BVH_Node,
    ray:    Ray,
    ray_t:  Interval
) -> bool, Hit_Record {
    record: Hit_Record;

    if !aabb_hit(node.bounding_box, ray, ray_t) {
        return false, record;
    }

    hit_left, record_left := hittable_hit(node.left, ray, ray_t);

    right_t_max:     float32 = ifx hit_left then record_left.t else ray_t.max;
    hit_right, record_right := hittable_hit(node.right, ray, make_interval(ray_t.min, right_t_max));

    if hit_right {
        return true, record_right;
    }

    return hit_left, record_left;
}

#scope_file

make_bvh_node :: (
    objects: [] *Hittable,
    start:       s64,
    end:         s64
) -> BVH_Node {
    node: BVH_Node;

    // Build the bounding box of the span of source objects.
    node.bounding_box = AABB_EMPTY;
    for object_index: start..end - 1 {
        node.bounding_box = make_aabb(node.bounding_box, objects[object_index].bounding_box);
    }

    // Split along the longest axis of that box.
    axis: s64 = aabb_longest_axis(node.bounding_box);

    object_span: s64 = end - start;
    if object_span == 1 {
        node.left  = objects[start];
        node.right = objects[start];
    } else if object_span == 2 {
        node.left  = objects[start];
        node.right = objects[start + 1];
    } else {
        quick_sort(array_view(objects, start, object_span), axis, box_axis_compare);

        middle: s64  = start + object_span / 2;
        left_node   := New(BVH_Node);
        right_node  := New(BVH_Node);
        left_node.*  = make_bvh_node(objects, start, middle);
        right_node.* = make_bvh_node(objects, middle, end);
        node.left    = left_node;
        node.right   = right_node;
    }

    return node;
}

// Orders two hittables by where their bounding boxes start along the given axis.
// Returns a negative number if "a" comes first, a positive number if "b" comes first, otherwise 0.
box_axis_compare :: (
    a:    *Hittable,
    b:    *Hittable,
    axis:  s64
) -> s64 {
    a_axis_interval: Interval = a.bounding_box.axis_interval[axis];
    b_axis_interval: Interval = b.bounding_box.axis_interval[axis];

    if a_axis_interval.min < b_axis_interval.min then return -1;
    if a_axis_interval.min > b_axis_interval.min then return  1;
    return 0;
}
