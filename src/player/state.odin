package player

import "../input"
import mhps "../movable_helpers"
import rlh "../raylib_helpers"
import "core:fmt"

// process the state for this frame and act accordingly
player_state_process_new :: proc(player: ^Player, delta: f32) {
	// update previous state
	player.prev_state = player.state

	// aerial states
	// some grounded states may depend on aerial states, so it gets processed first
	switch player.air_state {
	case .Grounded:
		player_grounded_air_state(player)

	case .Falling:
		player_falling_air_state(player, delta)

	case .Jumping:
		player_jumping_air_state(player, delta)
	}

	// general states
	switch player.state {
	case .Idle:
		player_idle_state(player, delta)

	case .Decelerating:
		player_decelerating_state(player, delta)

	case .Walking:
		player_walking_state(player, delta)

	case .Running:
		player_running_state(player, delta)

	case .WalkingTurn:
		player_walking_turn_state(player, delta)

	case .RunningTurn:
		player_running_turn_state(player, delta)
	}
}

// transition between the state the player is at, and the next one
player_change_state :: proc(player: ^Player, next: Player_State) {
	// don't change states if transitioning to the same one
	if player.state == next do return

	// cant do turn around while in the air
	if (next == .WalkingTurn || next == .RunningTurn) && player.air_state != .Grounded do return

	player.prev_state = player.state
	player.state = next

	#partial switch next {
	case .RunningTurn:
		// start the pushback timer
		rlh.timer_activate(&player.running_turn_push_timer)
		// need this to go back to after we finish a running turnaround :p
		player.vel_x_before_turnaround = player.velocity.x

	case .Running:
		// get us back to our velocity before the turnaround
		if player.prev_state == .RunningTurn {
			player.velocity.x = abs(player.vel_x_before_turnaround) * f32(player.direction.x)
		}
	}
}

// REGULAR STATE PROCESSING

// currently does literally nothing except transition into other states lmao, animations are not added yet.
player_idle_state :: proc(player: ^Player, delta: f32) {
	// TRANSITIONS
	if input.action_is_down(input.acts.run) {
		player_change_state(player, .Running)
	} else if input.action_is_down(input.acts.move_left) ||
	   input.action_is_down(input.acts.move_right) {
		player_change_state(player, .Walking)
	}
}

// slow down when the player isn't going anywhere
player_decelerating_state :: proc(player: ^Player, delta: f32) {
	mhps.move_towards(&player.velocity.x, 0, player.attrs.decel * delta)

	// TRANSITIONS
	if input.action_is_down(input.acts.run) {
		player_change_state(player, .Running)
	} else if input.action_is_down(input.acts.move_left) ||
	   input.action_is_down(input.acts.move_right) {
		// walking one way, pushing the other
		opposing_vel := player.velocity.x * f32(player.input_dir_x) < 0
		if opposing_vel {
			player_change_state(player, .WalkingTurn)
		} else {
			player_change_state(player, .Walking)
		}
	} else if player.velocity.x == 0 {
		player_change_state(player, .Idle)
	}
}

// start walkin bud
player_walking_state :: proc(player: ^Player, delta: f32) {
	input_dir_x_num := f32(player.input_dir_x)
	mhps.move_towards(
		&player.velocity.x,
		player.attrs.speed * input_dir_x_num,
		player.attrs.accel * delta,
	)

	// TRANSITIONS
	opposing_vel := player.velocity.x * f32(player.input_dir_x) < 0
	if input.action_is_down(input.acts.run) {
		player_change_state(player, .Running)
	} else if opposing_vel &&
	   (input.action_is_down(input.acts.move_left) ||
			   input.action_is_down(input.acts.move_right)) {
		player_change_state(player, .WalkingTurn)
	} else if !(input.action_is_down(input.acts.move_left) ||
		   input.action_is_down(input.acts.move_right)) {
		player_change_state(player, .Decelerating)
	}
}

// RUN BOY (i mean girl)
player_running_state :: proc(player: ^Player, delta: f32) {
	fmt.println("running lmao")
	SPEED_BOOST :: 2
	ACCELERATION_BOOST :: 2

	mhps.move_towards(
		&player.velocity.x,
		player.attrs.speed * SPEED_BOOST * f32(player.direction.x),
		player.attrs.accel * ACCELERATION_BOOST * delta,
	)

	// TRANSITIONS
	opposing_vel := player.velocity.x * f32(player.input_dir_x) < 0
	if opposing_vel && input.action_is_down(input.acts.run) {
		player_change_state(player, .RunningTurn)
	} else if !input.action_is_down(input.acts.run) {
		if (input.action_is_down(input.acts.move_left) ||
			   input.action_is_down(input.acts.move_right)) {
			player_change_state(player, .Walking)
		} else {
			player_change_state(player, .Decelerating)
		}
	}
}

// just stop really fast pretty please
player_walking_turn_state :: proc(player: ^Player, delta: f32) {
	decel_force_mult: f32 = 7.0
	mhps.move_towards(&player.velocity.x, 0, player.attrs.decel * decel_force_mult * delta)

	// TRANSITIONS
	opposing_vel := player.velocity.x * f32(player.input_dir_x) < 0
	if !opposing_vel { 	// at zero :333
		if input.action_is_down(input.acts.run) {
			player_change_state(player, .Running)
		} else if input.action_is_down(input.acts.move_left) ||
		   input.action_is_down(input.acts.move_right) {
			player_change_state(player, .Walking)
		} else {
			player_change_state(player, .Decelerating)
		}
	}
}

// slippery slidey yayy
player_running_turn_state :: proc(player: ^Player, delta: f32) {
	// update running turnaround timer
	rlh.timer_update(&player.running_turn_push_timer)
	running_turn_complete := !player.running_turn_push_timer.active

	// NOTE(steak): shouldn't be able to change while in this state
	dir_x_num := f32(player.direction.x)

	if !running_turn_complete {
		SLIDING_BACK_FORCE :: 100
		SLIDING_BACK_SPEED :: 1500
		mhps.move_towards(
			&player.velocity.x,
			SLIDING_BACK_FORCE * dir_x_num,
			SLIDING_BACK_SPEED * delta,
		)
	} else if player.air_state == .Grounded { 	// TRANSITION (no 'S' this time lol)
		// if they're not on the ground, stall in the air until they fall to the ground
		player_change_state(player, .Running)
	}
}
