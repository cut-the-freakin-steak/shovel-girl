package collision

import "core:math"
import rl "vendor:raylib"

// convert a raylib (top-left origin) rect into an OBB (centered origin)
obb_from_rl_rect :: proc(rect: rl.Rectangle, rotation_rad: f32 = 0) -> OBB {
	half_size := Vec2{rect.width, rect.height} * 0.5
	return {
		center    = Vec2{rect.x, rect.y} + half_size,
		half_size = half_size,
		rotation  = rotation_rad,
	}
}

// debug-draw any shape using raylib primitives
draw_shape_lines :: proc(shape: Shape, color: rl.Color) {
	switch s in shape {
	case Circle:
		rl.DrawCircleLinesV(s.center, s.radius, color)

	case OBB:
		corners := obb_corners(s)
		for i in 0 ..< len(corners) {
			rl.DrawLineV(corners[i], corners[(i + 1) % len(corners)], color)
		}

	case Polygon:
		for i in 0 ..< len(s.verts) {
			rl.DrawLineV(s.verts[i], s.verts[(i + 1) % len(s.verts)], color)
		}
	}
}
