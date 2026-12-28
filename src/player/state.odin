package player

import "../input"
import mhps "../movable_helpers"
import "core:fmt"

player_state_process_new :: proc(player: ^Player, delta: f32) {
	// update previous state
	player.prev_state = player.state

	// general states
	switch player.state {
	case .Idle:
		player_idle_state(player, delta)

	case .Decelerating:
		player_decelerating_state(player, delta)

	case .Walking:
		player_walking_state(player, delta)
	}

	// aerial states
	switch player.air_state {
	case .Grounded:
		player_grounded_air_state(player)

	case .Falling:
		player_falling_air_state(player, delta)

	case .Jumping:
		player_jumping_air_state(player, delta)
	}
}

// REGULAR STATE PROCESSING

// currently does literally nothing except transition into other states lmao, animations are not added yet.
player_idle_state :: proc(player: ^Player, delta: f32) {
	ensure(player.velocity.x == 0)

	// TRANSITIONS
	if input.action_is_down(input.acts.move_left) || input.action_is_down(input.acts.move_right) {
		if input.action_is_down(input.acts.run) {
			player.state = .Running
		} else {
			player.state = .Walking
		}
	}
}

player_decelerating_state :: proc(player: ^Player, delta: f32) {
	mhps.move_towards(&player.velocity.x, 0, player.attr.decel * delta)

	// TRANSITIONS
	if input.action_is_down(input.acts.run) {
		player.state = .Running
	} else if input.action_is_down(input.acts.move_left) ||
	   input.action_is_down(input.acts.move_right) {
		// walking one way, pushing the other
		opposing_vel := player.velocity.x * f32(player.input_dir_x) < 0
		if opposing_vel {
			player.state = .WalkingTurn
		} else {
			player.state = .Walking
		}
	} else if player.velocity.x == 0 {
		player.state = .Idle
	}
}

player_walking_state :: proc(player: ^Player, delta: f32) {
	input_dir_x_num := f32(player.input_dir_x)
	mhps.move_towards(
		&player.velocity.x,
		player.attr.speed * input_dir_x_num,
		player.attr.accel * delta,
	)

	// TRANSITIONS
	if input.action_is_down(input.acts.run) {
		player.state = .Running
	} else if input.action_is_down(input.acts.move_left) ||
	   input.action_is_down(input.acts.move_right) {
	}
}
