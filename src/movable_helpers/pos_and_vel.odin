package move_helpers

import rl "vendor:raylib"

// NOTE(steak): most of this code is copied from various examples and i don't exactly get it. apologies.

import "core:math"
import "core:math/linalg"

Position :: rl.Vector2
Velocity :: rl.Vector2

// applies friction for a velocity vec2
velocity_friction :: proc(vel: ^Velocity, friction: f32, dt: f32) {
	damping := math.pow(friction, dt)
	vel^ *= damping
}

velocity_clamp_speed :: proc(vel: ^Velocity, max_speed: f32) {
	speed := linalg.length(vel^)
	if speed > max_speed && speed > 0 {
		vel^ = linalg.normalize(vel^) * max_speed
	}
}

// applies the theoretical velocity into the actual position of an object
velocity_integrate :: proc(pos: ^Position, vel: Velocity, dt: f32) {
	pos^ += vel * dt
}

move_towards_f32 :: proc(current: ^f32, target, max_step: f32) {
	if current^ < target {
		current^ = min(current^ + max_step, target)
	} else {
		current^ = max(current^ - max_step, target)
	}
}

move_towards_vel :: proc(current_vel: ^Velocity, target_vel: Velocity, max_step: f32) {
	move_towards_f32(&current_vel.x, target_vel.x, max_step)
	move_towards_f32(&current_vel.y, target_vel.y, max_step)
}

move_towards :: proc {
	move_towards_f32,
	move_towards_vel,
}
