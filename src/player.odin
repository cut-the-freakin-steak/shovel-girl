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
	position:                        Position,
	velocity, vel_before_turnaround: Velocity,
	direction:                       Direction,
	input_dir_x, prev_input_dir_x:   Input_Dir_X,
	state, prev_state:               Player_State,
	turnaround_window:               rlh.Timer,
	running_turn_push_timer:         rlh.Timer,
}

Player_State :: enum {
	Idle,
	Walking,
	Running,
	RunningTurn,
	WalkingTurn,
	Jumping,
}

// make a player with sensible defaults
player_make_default :: proc(position: Position = {100, 100}) -> Player {
	return Player {
		position                = position,
		velocity                = {0, 0},
		direction               = {.Right, .Down},
		input_dir_x             = .None,
		prev_input_dir_x        = .None,
		state                   = .Idle,
		prev_state              = .Idle,
		running_turn_push_timer = rlh.timer_make(duration = .5),
		// IMPORTANT: CHANGE THIS SHIT WHEN YOU'RE DONE DEBUGGING THE IDLE TURNAROUND WINDOW !!!!!!!!
		turnaround_window       = rlh.timer_make(duration = 1.1),
	}
}

player_draw :: proc(player: ^Player) {
	rl.DrawRectangle(i32(player.position.x), i32(player.position.y), 30, 60, rl.RAYWHITE)
}

player_input_process :: proc(player: ^Player, dt: f32) {
	// update turnaround timers
	rlh.timer_update(&player.turnaround_window)
	running_turn_complete := rlh.timer_update(&player.running_turn_push_timer)

	if player.running_turn_push_timer.active &&
	   !running_turn_complete &&
	   player.state == .RunningTurn {
		return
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

	// don't even ask me.
	turning_around :=
		player.input_dir_x != player.prev_input_dir_x &&
		player.input_dir_x != .None &&
		player.prev_input_dir_x != .None &&
		(player.prev_state == .Running ||
				player.prev_state == .Walking ||
				(player.prev_state == .Idle &&
						player.turnaround_window.active &&
						f32(player.direction.x) != f32(player.input_dir_x)))

	// current state conclusion
	if turning_around && player.prev_state == .Running {
		player.state = .RunningTurn
		fmt.println("running tuuurn")
	} else if turning_around && player.prev_state == .Walking {
		player.state = .WalkingTurn
	} else if running_toggle {
		player.state = .Running
	} else if moving {
		player.state = .Walking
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
		// very short walking turnaround window timer for if the user clicks in the other direction right after stopping
		if player.prev_state != .Idle {
			rlh.timer_activate(&player.turnaround_window)
		}
		move_towards(&player.velocity, Velocity{0, 0}, decel_speed * delta)

	case .Walking:
		// just move, smile
		move_towards(&player.velocity.x, max_speed * input_dir_x_num, accel_speed * delta)

	case .Running:
		if player.input_dir_x == .None {
			input_dir_x_num = f32(player.direction.x)
		}
		// get us back to our velocity before the turnaround
		if player.prev_state == .RunningTurn {
			player.velocity.x = abs(player.vel_before_turnaround.x) * input_dir_x_num
			break
		}

		move_towards(&player.velocity.x, max_speed * input_dir_x_num, accel_speed * delta)

	case .WalkingTurn:
		fmt.println("walking tuuurn")

	case .RunningTurn:
		rlh.timer_activate(&player.running_turn_push_timer)
		// direction can't change when doing turnaround while running
		move_towards(&player.velocity.x, input_dir_x_num * 100, 1500 * delta)
	}

	// need this to go back to after we finish a running turnaround
	if player.prev_state == .RunningTurn && player.state != .RunningTurn {
		player.vel_before_turnaround = player.velocity
	}
}
