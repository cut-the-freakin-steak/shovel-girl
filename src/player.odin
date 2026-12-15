package main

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
	running_toggle := rl.IsKeyDown(.LEFT_SHIFT)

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

	max_speed: f32 = 50
	accel_speed: f32 = 20
	decel_speed: f32 = 5

	if running {
		accel_speed *= 2
		max_speed *= 3
	}

	velocity_clamp_speed(&player.velocity, max_speed)

	#partial switch player.state {
	case .Idle:
		// TODO: fuck
		move_towards(&player.velocity, {0, 0}, decel_speed)

	case .Walking, .Running:
		move_towards(&player.velocity.x, f32(player.direction.x) * max_speed, accel_speed)
	}
}
