package collision

import "core:math"
import "core:math/linalg"

Vec2 :: linalg.Vector2f32

Collision_Info :: struct {
	normal: Vec2,
	depth:  f32,
}

Projection :: struct {
	min: f32,
	max: f32,
}

// projects all vertices of a polygon onto a normalized axis
project_poly :: proc(verts: []Vec2, axis: Vec2) -> Projection {
	initial := linalg.dot(verts[0], axis)
	projection := Projection {
		min = initial,
		max = initial,
	}

	for vertex in verts[1:] {
		vertex_proj := linalg.dot(vertex, axis)
		projection.min = min(projection.min, vertex_proj)
		projection.max = max(projection.max, vertex_proj)
	}

	return projection
}

// computes geometric center (centroid) of a polygon
poly_center :: proc(verts: []Vec2) -> Vec2 {
	sum: Vec2

	for vertex in verts {
		sum += vertex
	}

	return sum / f32(len(verts))
}

// tests two convex polygons (vertices in a world space, clockwise or counter-clockwise)
// behaves according to the separating axis theorem
sat_poly_poly :: proc(poly_a, poly_b: []Vec2) -> (info: Collision_Info, hit: bool) {
	if len(poly_a) < 3 || len(poly_b) < 3 {
		return {}, false
	}

	min_overlap := max(f32)
	smallest_axis: Vec2

	// test edges of both polygons using a helper loop
	polys := [2][]Vec2{poly_a, poly_b}

	for verts in polys {
		count := len(verts)
		for i in 0 ..< count {
			poly_1 := verts[i]
			poly_2 := verts[(i + 1) % count]

			edge := poly_2 - poly_1
			axis := Vec2{-edge.y, edge.x}
			length := linalg.length(axis)
			if length <= math.F32_EPSILON {
				continue // skip degenerate (lol) zero-length edges
			}

			axis /= length

			proj_a := project_poly(poly_a, axis)
			proj_b := project_poly(poly_b, axis)

			// check for separating gap
			if proj_a.max < proj_b.min || proj_b.max < proj_a.min {
				return {}, false
			}

			// calculate overlap interval
			overlap := min(proj_a.max, proj_b.max) - max(proj_a.min, proj_b.min)
			if overlap < min_overlap {
				min_overlap = overlap
				smallest_axis = axis
			}
		}
	}

	// ensure collision normal points from a to b
	center_dir := poly_center(poly_b) - poly_center(poly_a)
	if linalg.dot(center_dir, smallest_axis) < 0 {
		smallest_axis = -smallest_axis
	}

	return {normal = smallest_axis, depth = min_overlap}, true
}

// shapes !!! yayyy boring theorem over !!!!

// circle :3
Circle :: struct {
	center: Vec2,
	radius: f32,
}

// oriented bounding box (supports rotated rectangles)
OBB :: struct {
	center:    Vec2,
	half_size: Vec2,
	rotation:  f32, // in radians
}

// arbitrary ***CONVEX*** polygon (vertices in world space, clockwise or counter-clockwise)
Polygon :: struct {
	verts: []Vec2,
}

Shape :: union #no_nil {
	OBB,
	Circle,
	Polygon,
}

obb_corners :: proc(box: OBB) -> [4]Vec2 {
	cos_rot := math.cos(box.rotation)
	sin_rot := math.sin(box.rotation)

	axis_x := Vec2{cos_rot, sin_rot} * box.half_size.x
	axis_y := Vec2{-sin_rot, cos_rot} * box.half_size.y

	return {
		box.center - axis_x - axis_y, // top left
		box.center + axis_x - axis_y, // top left
		box.center + axis_x + axis_y, // top left
		box.center - axis_x + axis_y, // top left
	}
}

sat_circle_poly :: proc(circle: Circle, verts: []Vec2) -> (info: Collision_Info, hit: bool) {
	if len(verts) < 3 {
		return {}, false
	}

	min_overlap := max(f32)
	smallest_axis: Vec2

	// test all polygon edge normals
	count := len(verts)
	for i in 0 ..< count {
		edge := verts[(i + 1) % count] - verts[i]
		axis := Vec2{-edge.y, edge.x}
		len_sq := linalg.length2(axis)
		if len_sq <= math.F32_EPSILON {
			continue
		}
		axis /= math.sqrt(len_sq)

		if !test_circle_poly_axis(circle, verts, axis, &min_overlap, &smallest_axis) {
			return {}, false
		}
	}

	// find closest polygon vertex to circle center and test that axis
	closest_vert := verts[0]
	min_dist_sq := linalg.length2(circle.center - verts[0])
	for vertex in verts[1:] {
		dist_sq := linalg.length2(circle.center - vertex)
		if dist_sq < min_dist_sq {
			min_dist_sq = dist_sq
			closest_vert = vertex
		}
	}

	// what kinda name is voronoi.
	voronoi_axis := closest_vert - circle.center
	len_sq := linalg.length2(voronoi_axis)
	if len_sq > math.F32_EPSILON {
		voronoi_axis /= math.sqrt(len_sq)
		if !test_circle_poly_axis(circle, verts, voronoi_axis, &min_overlap, &smallest_axis) {
			return {}, false
		}
	}

	poly_center := poly_center(verts)
	if linalg.dot(poly_center - circle.center, smallest_axis) < 0 {
		smallest_axis = -smallest_axis
	}

	return Collision_Info{normal = smallest_axis, depth = min_overlap}, true
}

@(private)
test_circle_poly_axis :: proc(
	circle: Circle,
	verts: []Vec2,
	axis: Vec2,
	min_overlap: ^f32,
	smallest_axis: ^Vec2,
) -> bool {
	poly_proj := project_poly(verts, axis)

	// project circle (center +/- radius)
	circle_proj := linalg.dot(circle.center, axis)
	circle_min := circle_proj - circle.radius
	circle_max := circle_proj + circle.radius

	if poly_proj.max < circle_min || circle_max < poly_proj.min {
		return false
	}

	overlap := min(poly_proj.max, circle_max) - max(poly_proj.min, circle_min)
	if overlap < min_overlap^ {
		min_overlap^ = overlap
		smallest_axis^ = axis
	}

	return true
}

collide_circle_circle :: proc(a, b: Circle) -> (info: Collision_Info, hit: bool) {
	delta := b.center - a.center
	dist_sq := linalg.length2(delta)
	rad_sum := a.radius + b.radius

	if dist_sq >= rad_sum * rad_sum {
		return {}, false
	}

	dist := math.sqrt(dist_sq)
	normal := dist > math.F32_EPSILON ? delta / dist : Vec2{1, 0} // faaancy turnary :p

	return {normal = normal, depth = rad_sum - dist}, true
}

sat_collides :: proc(a, b: Shape) -> (info: Collision_Info, hit: bool) {
	switch shape_a in a {
	case Circle:
		switch shape_b in b {
		case Circle:
			return collide_circle_circle(shape_a, shape_b)

		case OBB:
			corners := obb_corners(shape_b)
			return sat_circle_poly(shape_a, corners[:])

		case Polygon:
			return sat_circle_poly(shape_a, shape_b.verts)
		}

	case OBB:
		corners_a := obb_corners(shape_a)
		switch shape_b in b {
		case Circle:
			res := sat_circle_poly(shape_b, corners_a[:]) or_return
			res.normal = -res.normal // flip so normal still points A -> B
			return res, true

		case OBB:
			corners_b := obb_corners(shape_b)
			return sat_poly_poly(corners_a[:], corners_b[:])

		case Polygon:
			return sat_poly_poly(corners_a[:], shape_b.verts)
		}

	case Polygon:
		switch shape_b in b {
		case Circle:
			res := sat_circle_poly(shape_b, shape_a.verts) or_return
			res.normal = -res.normal // read reason above
			return res, true

		case OBB:
			corners_b := obb_corners(shape_b)
			return sat_poly_poly(shape_a.verts, corners_b[:])

		case Polygon:
			return sat_poly_poly(shape_a.verts, shape_b.verts)
		}
	}

	// i got nothin :/
	return {}, false
}
