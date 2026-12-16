package main

import "core:fmt"
import rl "vendor:raylib"

import rlh "rl_helpers"

Player :: struct {
	position:         Position,
	velocity:         Velocity,
	direction:        Direction,
	prev_direction:   Direction,
	state:            Player_State,
	turnaround_timer: rlh.Timer,
}

Player_State :: enum {
	Idle,
	Walking,
	Running,
	Turnaround,
	Jumping,
}

player_draw :: proc(player: ^Player) {
	rl.DrawRectangle(i32(player.position.x), i32(player.position.y), 30, 60, rl.RAYWHITE)
}

player_input_process :: proc(player: ^Player, dt: f32) {
	turnround_complete := rlh.timer_update(&player.turnaround_timer)
	if !turnround_complete && player.state == .Turnaround {
		fmt.println("turnaround timer active:", rlh.timer_progress(player.turnaround_timer))
		return
	} else {
		fmt.println("dooone")
		rlh.timer_deactivate(&player.turnaround_timer)
	}

	// movement
	running_toggle := rl.IsKeyDown(.LEFT_SHIFT)

	moving := false

	// update previous direction (for turnaround)
	player.prev_direction = player.direction

	// update direction
	if rl.IsKeyDown(.LEFT) {
		player.direction.x = .Left
		moving = true
	} else if rl.IsKeyDown(.RIGHT) {
		player.direction.x = .Right
		moving = true
	} else if running_toggle {
		moving = true
	} else {
		moving = false
	}

	// state conclusion
	if player.state == .Running && player.direction.x != player.prev_direction.x {
		player.state = .Turnaround
	} else if moving {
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
	MAX_MAX_SPEED :: 5000 // please don't go past this bruh
	max_speed: f32 = 500
	accel_speed: f32 = 500
	decel_speed: f32 = 1800

	if player.state == .Running {
		accel_speed *= 2
		decel_speed *= 2
		max_speed *= 3
	}

	velocity_clamp_speed(&player.velocity, MAX_MAX_SPEED)

	#partial switch player.state {
	case .Idle:
		move_towards(&player.velocity, Velocity{0, 0}, decel_speed * delta)

	case .Walking, .Running:
		// max_speed changes depending on if running, so both states are homogenous (epic vocab)
		move_towards(&player.velocity.x, f32(player.direction.x) * max_speed, accel_speed * delta)

	case .Turnaround:
		rlh.timer_activate(&player.turnaround_timer)
		if rlh.timer_progress(player.turnaround_timer) < 0.5 {
			move_towards(&player.velocity.x, f32(player.direction.x) * 50, 50 * delta)
		}
	}
}
