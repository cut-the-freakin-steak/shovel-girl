package player

import coll "../collision"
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
	attrs:                         Player_Attributes,
	coll_body:                     coll.Body,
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
		attrs                   = PLAYER_DEFAULT_ATTRIBUTES,
		coll_body               = coll.body_make(position, mhps.Velocity{0, 0}),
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
	MAX_SPEED :: 5000 // please don't go past this bruh
	mhps.velocity_clamp_speed(&player.velocity, MAX_SPEED)

	// input related stuff
	// update previous direction (for turnaround)
	player.prev_input_dir_x = player.input_dir_x

	// update directions
	if input.action_is_down(input.acts.move_left) {
		if player.state != .RunningTurn &&
		   (player.air_state == .Grounded ||
				   (player.air_state != .Grounded && player.state != .Running)) {
			player.direction.x = .Left
		}
		player.input_dir_x = .Left
	} else if input.action_is_down(input.acts.move_right) {
		if player.state != .RunningTurn &&
		   (player.air_state == .Grounded ||
				   (player.air_state != .Grounded && player.state != .Running)) {
			player.direction.x = .Right
		}
		player.input_dir_x = .Right
	} else {
		player.input_dir_x = .None
	}
}
