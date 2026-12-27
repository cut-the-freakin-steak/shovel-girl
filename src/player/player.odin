package player

import "core:fmt"

import "../input"
import mhps "../movable_helpers"
import rlh "../raylib_helpers"
import rl "vendor:raylib"

Input_Dir_X :: enum {
	None  = 0,
	Left  = -1,
	Right = 1,
}

// `direction` is for sprites and visual stuff, `input_dir_x` and its previous counterpart is for backend stuff mostly
Player :: struct {
	attr:                          Player_Attributes,
	position:                      mhps.Position,
	velocity:                      mhps.Velocity,
	vel_x_before_turnaround:       f32,
	direction:                     mhps.Direction,
	input_dir_x, prev_input_dir_x: Input_Dir_X,
	state, prev_state:             Player_State,
	jumps_left:                    u8,
	air_state:                     Player_Air_State,
	running_turn_push_timer:       rlh.Timer,
	coyote_timer:                  rlh.Timer,
	jump_buffer_timer:             rlh.Timer,
}

// aerial stuff, some quadratic stuff
JUMP_HEIGHT :: 53
JUMP_TIME_TO_PEAK :: 0.35
JUMP_TIME_TO_DESCENT :: 0.28
JUMP_VELOCITY :: ((2.0 * JUMP_HEIGHT) / JUMP_TIME_TO_PEAK) * -1
JUMP_GRAVITY :: ((-2.0 * JUMP_HEIGHT) / (JUMP_TIME_TO_PEAK * JUMP_TIME_TO_PEAK)) * -1
FALL_GRAVITY :: ((-2.0 * JUMP_HEIGHT) / (JUMP_TIME_TO_DESCENT * JUMP_TIME_TO_DESCENT)) * -1

// some stuff every `Player` has to have, but are mostly set in stone (also i don't wanna clog up the main struct)
Player_Attributes :: struct {
	speed:              f32,
	accel:              f32,
	decel:              f32,
	jump_gravity:       f32,
	jump_vel:           f32,
	var_jump_mult:      f32,
	fall_gravity:       f32,
	terminal_vel:       f32,
	max_jumps:          u8,
	coyote_window:      f32,
	jump_buffer_window: f32,
}

PLAYER_DEFAULT_ATTRIBUTES :: Player_Attributes {
	speed              = 250.,
	accel              = 500.,
	decel              = 1600.,
	jump_gravity       = JUMP_GRAVITY,
	jump_vel           = JUMP_VELOCITY,
	var_jump_mult      = .5,
	fall_gravity       = FALL_GRAVITY,
	terminal_vel       = 350.,
	max_jumps          = 1,
	coyote_window      = .1,
	jump_buffer_window = .12,
}

Player_State :: enum {
	Idle,
	Decelerating,
	Walking,
	Running,
	RunningTurn,
	WalkingTurn,
}

Player_Air_State :: enum {
	Grounded,
	Falling,
	Jumping,
}

// make a player with sensible defaults
player_make_default :: proc(position: mhps.Position = {100, 100}) -> Player {
	return Player {
		attr                    = PLAYER_DEFAULT_ATTRIBUTES,
		position                = position,
		velocity                = {0, 0},
		direction               = {.Right, .Down},
		input_dir_x             = .None,
		prev_input_dir_x        = .None,
		state                   = .Idle,
		prev_state              = .Idle,
		jumps_left              = PLAYER_DEFAULT_ATTRIBUTES.max_jumps,
		air_state               = .Falling,
		running_turn_push_timer = rlh.timer_make(duration = .5),
		coyote_timer            = rlh.timer_make(duration = .13),
		jump_buffer_timer       = rlh.timer_make(duration = .1),
	}
}

// draws player lmao
player_draw :: proc(player: ^Player, sprite: rl.Texture2D) {
	width := f32(sprite.width)
	height := f32(sprite.height)

	rl.DrawTexturePro(
		sprite,
		rl.Rectangle{0, 0, width * f32(player.direction.x), height},
		rl.Rectangle{player.position.x, player.position.y, width, height},
		rl.Vector2{0, 0},
		0,
		rl.WHITE,
	)
}

player_global_process :: proc(player: ^Player, delta: f32) {
	// apply gravity
	// going upwards
	if player.velocity.y < 0. {
		player.velocity.y += JUMP_GRAVITY * delta
	} else { 	// not going upwards
		player.velocity.y += FALL_GRAVITY * delta
	}

	// direction stuff
	player.prev_input_dir_x = player.input_dir_x
	if input.action_is_down(input.move_left) {
		player.direction.x = .Left
		player.input_dir_x = .Left
	} else if input.action_is_down(input.move_right) {
		player.direction.x = .Right
		player.input_dir_x = .Right
	} else {
		player.input_dir_x = .None
	}
}

// TODO: AAAHHH
player_state_process_new :: proc(player: ^Player, delta: f32) {
	#partial switch player.state {
	case .Idle:
		player_idle_state(player, delta)
	}
}

player_idle_state :: proc(player: ^Player, delta: f32) {
	// do literally nothing except transition into other states lmao, animations are not added yet.
	ensure(player.velocity == mhps.Velocity{0, 0})

	// TRANSITIONS
	if input.action_is_down(input.move_left) || input.action_is_down(input.move_right) {
		if input.action_is_down(input.run) {  }
	}
}

// check for user input, and act accordingly
player_input_process :: proc(player: ^Player, delta: f32) {
	// REGULAR STATE INPUT
	// -------------------------------------------------------------------
	// update running turnaround timer
	running_turn_complete := rlh.timer_update(&player.running_turn_push_timer)

	if player.running_turn_push_timer.active &&
	   !running_turn_complete &&
	   player.state == .RunningTurn {
		player.prev_state = player.state
		return
	}

	// movement
	running_toggle := input.action_is_down(input.run)

	moving := false

	// update previous direction (for turnaround)
	player.prev_input_dir_x = player.input_dir_x

	// update direction
	if input.action_is_down(input.move_left) {
		player.direction.x = .Left
		player.input_dir_x = .Left
		moving = true
	} else if input.action_is_down(input.move_right) {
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
	} else if player.velocity.x != 0 {
		player.state = .Decelerating
	} else {
		player.state = .Idle
	}
	// -------------------------------------------------------------------
}

// check the state of a player, and do whatever needs to be done depending on it
player_state_process :: proc(player: ^Player, delta: f32) {
	MAX_SPEED :: 5000 // please don't go past this bruh

	speed := player.attr.speed
	accel := player.attr.accel
	decel := player.attr.decel

	if player.state == .Running {
		speed *= 2
		accel *= 2
		decel *= 2
	}

	mhps.velocity_clamp_speed(&player.velocity, MAX_SPEED)

	input_dir_x_num := f32(player.input_dir_x)

	if player.state == .RunningTurn && player.prev_state != .RunningTurn {
		// start the pushback timer
		rlh.timer_activate(&player.running_turn_push_timer)
		// need this to go back to after we finish a running turnaround :p
		player.vel_x_before_turnaround = player.velocity.x
	}

	switch player.state {
	case .Idle: // nothing for now :p
	case .Decelerating:
		mhps.move_towards(&player.velocity.x, 0, decel * delta)

	case .Walking:
		// just move, smile
		mhps.move_towards(&player.velocity.x, speed * input_dir_x_num, accel * delta)

	case .Running:
		if player.input_dir_x == .None {
			input_dir_x_num = f32(player.direction.x)
		}

		// get us back to our velocity before the turnaround
		if player.prev_state == .RunningTurn {
			player.velocity.x = abs(player.vel_x_before_turnaround) * input_dir_x_num
			break
		}

		mhps.move_towards(&player.velocity.x, speed * input_dir_x_num, accel * delta)

	case .WalkingTurn:
		// just stop really fast pretty please
		DECEL_FORCE_MULT :: 7
		mhps.move_towards(&player.velocity.x, 0, decel * DECEL_FORCE_MULT * delta)

	case .RunningTurn:
		// NOTE(steak): direction can't change when doing turnaround while running
		SLIDING_BACK_FORCE :: 100
		SLIDING_BACK_SPEED :: 1500
		mhps.move_towards(
			&player.velocity.x,
			SLIDING_BACK_FORCE * input_dir_x_num,
			SLIDING_BACK_SPEED * delta,
		)
	}
}

player_air_state_process :: proc(player: ^Player, delta: f32) {
	// .Grounded is set from .Falling eventually stopping
	if input.action_is_pressed(input.jump) && player.jumps_left > 0 {
		player.air_state = .Jumping
		player.velocity.y = player.attr.jump_vel
		fmt.println("jumpin")
	} else if player.velocity.y > 0 {
		player.air_state = .Falling
		fmt.println("fallin")
	} else if player.velocity.y == 0 {
		player.air_state = .Grounded
		player.jumps_left = player.attr.max_jumps
		fmt.println("groundin")
	}

	// gravity
	if player.air_state != .Grounded {
		if player.velocity.y < 0 {
			player.velocity.y += player.attr.jump_gravity * delta
		} else {
			player.velocity.y += player.attr.fall_gravity * delta
		}
	}

	if player.velocity.y > player.attr.terminal_vel {
		player.velocity.y = player.attr.terminal_vel
	}

	// HACK(steak): make the player not fall through the screen pretty please, remove later
	if player.position.y > 120 {
		player.position.y = 120
		player.velocity.y = 0
		player.air_state = .Grounded
	}
}
