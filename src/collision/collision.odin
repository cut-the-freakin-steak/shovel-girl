package collision

import "core:math"
import "core:math/linalg"

import mhps "../movable_helpers"

// check AABB before anything else, less computationally expensive
shapes_do_collide :: proc(a, b: Shape) -> (info: Collision_Info, hit: bool) {
	// collide_circle_circle is actually cheaper than the AABB thing :3
	#partial switch shape_a in a {
	case Circle:
		#partial switch shape_b in b {
		case Circle:
			return collide_circle_circle(shape_a, shape_b)
		}
	}

	a_aabb := shape_aabb(a)
	b_aabb := shape_aabb(b)

	if !aabb_collides(a_aabb, b_aabb) {
		return {}, false
	}

	return sat_collides(a, b)
}

Body :: struct {
	position:    mhps.Position,
	velocity:    mhps.Velocity,
	rotation:    f32, // in rads
	local_shape: Shape, // defined around {0, 0}
	world_shape: Shape, // updated from pos + rotation
	local_verts: []Vec2, // only needed if local_shape is a polygon
	world_verts: []Vec2, // preallocated `len(local_verts)`, which matches buffer
	is_static:   bool,
	bounds:      AABB,
}

sync_shape_position :: proc(body: ^Body) {
	switch local in body.local_shape {
	case Circle:
		body.world_shape = Circle {
			center = body.position + local.center,
			radius = local.radius,
		}

	case OBB:
		body.world_shape = OBB {
			center    = body.position + rotate_vec2(local.center, body.rotation),
			half_size = local.half_size,
			rotation  = local.rotation + body.rotation,
		}

	case Polygon:
		// transform local vertices into the preallocated world_verts buffer
		for v, i in body.local_verts {
			body.world_verts[i] = body.position + rotate_vec2(v, body.rotation)
		}

		body.world_shape = Polygon {
			verts = body.world_verts,
		}
	}
}

@(private)
rotate_vec2 :: proc(vec2: Vec2, radians: f32) -> Vec2 {
	if radians == 0 {
		return vec2
	}

	cos := math.cos(radians)
	sin := math.sin(radians)
	return Vec2 {
		vec2.x * cos - vec2.y * sin,
		vec2.x * sin + vec2.y * cos,
	}
}

step_collisions :: proc(bodies: []Body) {
	// update world space shapes and cache AABBs once per frame
	for &body in bodies {
		sync_shape_position(&body) // updates shape center/verts from b.pos
		body.bounds = shape_aabb(body.world_shape)
	}

	// check dyunamic bodies against everything else
	for i in 0 ..< len(bodies) {
		if bodies[i].is_static {
			continue
		}

		for j in 0 ..< len(bodies) {
			if i == j {
				continue
			}

			// avoid double checking two dynamic bodies
			if !bodies[j].is_static && j < i {
				continue
			}

			// reject simple cases using AABB
			if !aabb_collides(bodies[i].bounds, bodies[j].bounds) {
				continue
			}

			info := sat_collides(bodies[i].world_shape, bodies[j].world_shape) or_continue
			// resolution
			if bodies[j].is_static {
				bodies[i].position -= info.normal * info.depth

				// cancel velocity pushing into the wall so the body slides smoothly
				vn := linalg.dot(bodies[i].velocity, info.normal)
				if vn > 0 {
					bodies[i].velocity -= info.normal * vn
				}
			} else {
				// split pushback 50/50 between two dynamic bodies
				half_push := info.normal * (info.depth * f32(0.5))
				bodies[i].position -= half_push
				bodies[j].position += half_push

				// resync the second dynamic body as well
				sync_shape_position(&bodies[j])
				bodies[j].bounds = shape_aabb(bodies[j].world_shape)
			}

			// resync the primary dynamic body for any remaining contacts this frame
			sync_shape_position(&bodies[i])
			bodies[i].bounds = shape_aabb(bodies[i].world_shape)
		}
	}
}
