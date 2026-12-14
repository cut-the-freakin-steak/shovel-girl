package main

import rl "vendor:raylib"

// TEXT RELATED
// ------------------------------------------------------------

Dir_X :: enum {
	Left  = -1,
	Right = 1,
}

Dir_Y :: enum {
	Down = -1,
	Up   = 1,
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
