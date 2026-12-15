package main

import rl "vendor:raylib"

// DIRECTION
// ------------------------------------------------------------

Dir_X :: enum {
	Left  = -1,
	Right = 1,
	None  = 0,
}

// up is negative in raylib
Dir_Y :: enum {
	Up   = -1,
	Down = 1,
	None = 0,
}

Direction :: struct {
	x: Dir_X,
	y: Dir_Y,
}

direction_as_vec2 :: proc(dir: Direction) -> rl.Vector2 {
	return rl.Vector2{f32(dir.x), f32(dir.y)}
}

dir_x_opposite :: proc(dir_x: Dir_X) -> Dir_X {
	new_dir_x: Dir_X

	switch dir_x {
	case .Left:
		new_dir_x = .Right

	case .Right:
		new_dir_x = .Left

	case .None:
		new_dir_x = .None
	}

	return new_dir_x
}

dir_y_opposite :: proc(dir_y: Dir_Y) -> Dir_Y {
	new_dir_y: Dir_Y

	switch dir_y {
	case .Down:
		new_dir_y = .Up

	case .Up:
		new_dir_y = .Down

	case .None:
		new_dir_y = .None
	}

	return new_dir_y
}

direction_opposite_x :: proc(dir: Direction) -> Direction {
	return {
		x = dir_x_opposite(dir.x),
		y = dir.y,
	}
}

direction_opposite_y :: proc(dir: Direction) -> Direction {
	return {
		x = dir.x,
		y = dir_y_opposite(dir.y),
	}
}

direction_opposite :: proc(dir: Direction) -> Direction {
	return {
		x = dir_x_opposite(dir.x),
		y = dir_y_opposite(dir.y),
	}
}

// ------------------------------------------------------------

// POSITION AND VELOCITY
// ------------------------------------------------------------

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

move_towards_f32 :: proc(current: ^f32, target, max_step: f32) -> f32 {
	new_num: f32
	if current^ < target {
		new_num = min(current^ + max_step, target)
	}
	new_num = max(current^ - max_step, target)

	current^ = new_num
	return new_num
}

move_towards_vel :: proc(current_vel: ^Velocity, target_vel: Velocity, max_step: f32) -> Velocity {
	new_x := move_towards_f32(&current_vel.x, target_vel.x, max_step)
	new_y := move_towards_f32(&current_vel.y, target_vel.x, max_step)

	new_vel := Velocity{new_x, new_y}
	current_vel^ = new_vel
	return new_vel
}

move_towards :: proc {
	move_towards_f32,
	move_towards_vel,
}

// ------------------------------------------------------------
