package main

import "core:fmt"
import rl "vendor:raylib"

import rlh "rl_helpers"

Input_Dir_X :: enum {
	None  = 0,
	Left  = -1,
	Right = 1,
}

// `direction` is for sprites and visual stuff, `input_dir_x` and its previous counterpart is for backend stuff mostly
Player :: struct {
	position:              Position,
	velocity:              Velocity,
	vel_before_turnaround: Velocity,
	direction:             Direction,
	input_dir_x:           Input_Dir_X,
	prev_input_dir_x:      Input_Dir_X,
	state:                 Player_State,
	prev_state:            Player_State,
	turnaround_timer:      rlh.Timer,
}

Player_State :: enum {
	Idle,
	Walking,
	Running,
	Running_Turnaround,
	Jumping,
}

player_draw :: proc(player: ^Player) {
	rl.DrawRectangle(i32(player.position.x), i32(player.position.y), 30, 60, rl.RAYWHITE)
}

player_input_process :: proc(player: ^Player, dt: f32) {
	turnround_complete := rlh.timer_update(&player.turnaround_timer)
	if player.turnaround_timer.active &&
	   !turnround_complete &&
	   player.state == .Running_Turnaround {
		return
	} else {
		rlh.timer_deactivate(&player.turnaround_timer)
	}

	// movement
	running_toggle := rl.IsKeyDown(.LEFT_SHIFT)

	moving := false

	// update previous direction (for turnaround)
	player.prev_input_dir_x = player.input_dir_x

	// update direction
	if rl.IsKeyDown(.LEFT) {
		player.direction.x = .Left
		player.input_dir_x = .Left
		moving = true
	} else if rl.IsKeyDown(.RIGHT) {
		player.direction.x = .Right
		player.input_dir_x = .Right
		moving = true
	} else if running_toggle {
		player.input_dir_x = .None
		moving = true
	} else {
		player.input_dir_x = .None
		moving = false
	}

	// update previous state
	player.prev_state = player.state

	// current state conclusion
	if player.prev_state == .Running && player.input_dir_x != player.prev_input_dir_x {
		player.state = .Running_Turnaround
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
	max_speed: f32 = 250
	accel_speed: f32 = 500
	decel_speed: f32 = 1800

	if player.state == .Running {
		accel_speed *= 2
		decel_speed *= 2
		max_speed *= 2
	}

	velocity_clamp_speed(&player.velocity, MAX_MAX_SPEED)

	input_dir_x_num := f32(player.input_dir_x)

	#partial switch player.state {
	case .Idle:
		move_towards(&player.velocity, Velocity{0, 0}, decel_speed * delta)

	case .Walking, .Running:
		// get us back to our velocity before the turnaround
		if player.state == .Running && player.prev_state == .Running_Turnaround {
			player.velocity.x = abs(player.vel_before_turnaround.x) * input_dir_x_num
			break
		}

		// max_speed changes depending on if running, so both states are almost homogenous (epic vocab)
		move_towards(&player.velocity.x, max_speed * input_dir_x_num, accel_speed * delta)

	case .Running_Turnaround:
		rlh.timer_activate(&player.turnaround_timer)
		// direction can't change when doing turnaround while running
		move_towards(&player.velocity.x, input_dir_x_num * 100, 1500 * delta)
	}

	// need this to go back to after we finish turnaround
	if player.state != .Running_Turnaround {
		player.vel_before_turnaround = player.velocity
	}
}
