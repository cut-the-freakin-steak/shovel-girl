package main

import "core:fmt"
import rlh "rl_helpers"
import rl "vendor:raylib"

Input_Dir_X :: enum {
	None  = 0,
	Left  = -1,
	Right = 1,
}

// `direction` is for sprites and visual stuff, `input_dir_x` and its previous counterpart is for backend stuff mostly
Player :: struct {
	attr:                            Player_Attributes,
	position:                        Position,
	velocity, vel_before_turnaround: Velocity,
	direction:                       Direction,
	input_dir_x, prev_input_dir_x:   Input_Dir_X,
	state, prev_state:               Player_State,
	running_turn_push_timer:         rlh.Timer,
}

// some stuff every `Player` has to have, but are mostly set in stone (also i don't wanna clog up the main struct)
Player_Attributes :: struct {
	speed:     f32,
	accel:     f32,
	decel:     f32,
	gravity:   f32,
	jump_vel:  f32,
	max_jumps: u8,
}

PLAYER_DEFAULT_ATTRIBUTES :: Player_Attributes {
	speed     = 250.,
	accel     = 500.,
	decel     = 1600.,
	gravity   = 300.,
	jump_vel  = -150.,
	max_jumps = 1,
}

Player_State :: enum {
	Idle,
	Decelerating,
	Walking,
	Running,
	RunningTurn,
	WalkingTurn,
	Jumping,
}

// make a player with sensible defaults
player_make_default :: proc(position: Position = {100, 100}) -> Player {
	return Player {
		attr                    = PLAYER_DEFAULT_ATTRIBUTES,
		position                = position,
		velocity                = {0, 0},
		direction               = {.Right, .Down},
		input_dir_x             = .None,
		prev_input_dir_x        = .None,
		state                   = .Idle,
		prev_state              = .Idle,
		running_turn_push_timer = rlh.timer_make(duration = .5),
	}
}

player_draw :: proc(player: ^Player) {
	rl.DrawRectangle(i32(player.position.x), i32(player.position.y), 30, 60, rl.RAYWHITE)
}

player_input_process :: proc(player: ^Player, dt: f32) {
	// update running turnaround timer
	running_turn_complete := rlh.timer_update(&player.running_turn_push_timer)

	if player.running_turn_push_timer.active &&
	   !running_turn_complete &&
	   player.state == .RunningTurn {
		player.prev_state = player.state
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

	// moving one way, but pushing the other
	opposing_vel := player.velocity.x * f32(player.input_dir_x) < 0

	if opposing_vel {
		if player.prev_state == .Running || player.prev_state == .RunningTurn {
			player.state = .RunningTurn
		} else {
			player.state = .WalkingTurn
		}
	} else if running_toggle {
		player.state = .Running
	} else if moving {
		player.state = .Walking
	} else if player.velocity != {0, 0} {
		player.state = .Decelerating
	} else {
		player.state = .Idle
	}
}

player_process_state :: proc(player: ^Player, delta: f32) {
	MAX_SPEED :: 5000 // please don't go past this bruh

	speed := player.attr.speed
	accel := player.attr.accel
	decel := player.attr.decel

	if player.state == .Running {
		speed *= 2
		accel *= 2
		decel *= 2
	}

	velocity_clamp_speed(&player.velocity, MAX_SPEED)

	input_dir_x_num := f32(player.input_dir_x)

	if player.state == .RunningTurn && player.prev_state != .RunningTurn {
		// start the pushback timer
		rlh.timer_activate(&player.running_turn_push_timer)
		// need this to go back to after we finish a running turnaround :p
		player.vel_before_turnaround = player.velocity
	}

	// IMPORTANT: missing ~~~ .Jumping
	#partial switch player.state {
	case .Idle: // nothing for now :p
	case .Decelerating:
		move_towards(&player.velocity.x, 0, decel * delta)

	case .Walking:
		// just move, smile
		move_towards(&player.velocity.x, speed * input_dir_x_num, accel * delta)

	case .Running:
		if player.input_dir_x == .None {
			input_dir_x_num = f32(player.direction.x)
		}

		// get us back to our velocity before the turnaround
		if player.prev_state == .RunningTurn {
			player.velocity.x = abs(player.vel_before_turnaround.x) * input_dir_x_num
			break
		}

		move_towards(&player.velocity.x, speed * input_dir_x_num, accel * delta)

	case .WalkingTurn:
		// just stop really fast pretty please
		DECEL_FORCE_MULT :: 7
		move_towards(&player.velocity.x, 0, decel * DECEL_FORCE_MULT * delta)

	case .RunningTurn:
		// NOTE(steak): direction can't change when doing turnaround while running
		SLIDING_BACK_FORCE :: 100
		SLIDING_BACK_SPEED :: 1500
		move_towards(
			&player.velocity.x,
			SLIDING_BACK_FORCE * input_dir_x_num,
			SLIDING_BACK_SPEED * delta,
		)
	}
}
