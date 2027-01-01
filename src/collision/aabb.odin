package collision

import "core:math/linalg"

AABB :: struct {
	min: Vec2,
	max: Vec2,
}

// turn a shape into an AABB
shape_aabb :: proc(shape: Shape) -> AABB {
	switch s in shape {
	case Circle:
		r := Vec2{s.radius, s.radius}
		return AABB{min = s.center - r, max = s.center + r}

	case OBB:
		corners := obb_corners(s)
		return verts_aabb(corners[:])

	case Polygon:
		return verts_aabb(s.verts)
	}

	return {}
}

@(private)
verts_aabb :: proc(verts: []Vec2) -> AABB {
	if len(verts) == 0 {
		return {}
	}

	res := AABB {
		min = verts[0],
		max = verts[0],
	}
	for vertex in verts[1:] {
		res.min = linalg.min(res.min, vertex)
		res.max = linalg.max(res.max, vertex)
	}

	return res
}

// "simple" aabb overlap :p
aabb_collides :: proc(a, b: AABB) -> bool {
	return a.min.x <= b.max.x && a.max.x >= b.min.x && a.min.y <= b.max.y && a.max.y >= b.min.y
}
