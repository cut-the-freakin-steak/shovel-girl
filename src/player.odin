package main

import "core:math"
import rl "vendor:raylib"

Player :: struct {
	position:  Position,
	velocity:  Velocity,
	direction: Direction,
	state:     Player_State,
}

Player_State :: enum {
	Idle,
	Walking,
	Running,
	Jumping,
}

player_draw :: proc(player: ^Player) {
	rl.DrawRectangle(i32(player.position.x), i32(player.position.y), 30, 60, rl.RAYWHITE)
}

player_input_process :: proc(player: ^Player, dt: f32) {
	// movement
	running_toggle := false

	if rl.IsKeyDown(.LEFT_SHIFT) {
		running_toggle = true
	} else {
		running_toggle = false
	}

	moving := false

	if rl.IsKeyDown(.LEFT) {
		player.direction.x = .Left
		moving = true
	} else if rl.IsKeyDown(.RIGHT) {
		player.direction.x = .Right
		moving = true
	} else {
		player.direction.x = .None
	}

	if moving {
		if running_toggle {
			player.state = .Running
		} else {
			player.state = .Walking
		}
	} else {
		player.state = .Idle
	}
}

player_process_state :: proc(player: ^Player, delta: f32) {
	running := false

	if player.state == .Running {
		running = true
	}

	max_speed := f32(5000)
	accel_speed := f32(150)
	decel_speed := f32(20)

	if running {
		accel_speed *= 2
		max_speed *= 3
	}

	velocity_clamp_speed(&player.velocity, max_speed * delta)

	#partial switch player.state {
	case .Idle:
		player.velocity.x = math.lerp(player.velocity.x, 0., decel_speed * delta)

	case .Walking, .Running:
		switch player.direction.x {
		case .Left:
			player.velocity.x -= accel_speed * delta
		case .Right:
			player.velocity.x += accel_speed * delta
		case .None:
			player.velocity.x = math.lerp(player.velocity.x, 0., decel_speed * delta)
		}
	}
}
