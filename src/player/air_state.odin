package player

import "../input"

// transition between the air state the player's at right now, and the next one
player_change_air_state :: proc(player: ^Player, next: Player_Air_State) {
	if player.air_state == next do return
	player.air_state = next

	#partial switch next {
	case .Jumping:
		// do the actual jumping on the transition
		player.velocity.y = player.attrs.jump_vel
		player.jumps_left -= 1
	}
}

// AIR STATE PROCESSING

// just on the ground... groudin,,,,
player_grounded_air_state :: proc(player: ^Player) {
	// TEMP(steak): this will get removed when i actually do collisions, and make collisions stop stuff
	player.position.y = 120
	player.jumps_left = player.attrs.max_jumps

	// TRANSITIONS
	if input.action_is_pressed(input.acts.jump) {
		player_change_air_state(player, .Jumping)
	} else if player.velocity.y > 0 { 	// TODO(steak): when we get collisions up, we need to add a `collider_is_grounded` or something, and if not, then we transition to falling
		player_change_air_state(player, .Falling)
	}
}

// hey lois this reminds me of that one ultrakill level
player_falling_air_state :: proc(player: ^Player, delta: f32) {
	// apply gravity, don't go past terminal velocity
	player.velocity.y = min(
		player.velocity.y + player.attrs.fall_gravity * delta,
		player.attrs.terminal_vel,
	)

	// TRANSITIONS

	// HACK(steak): make the state grounded when the player reaches this.
	// this will be amended when i finish working on collisions and add an actual floor
	if player.position.y > 120 {
		player.velocity.y = 0
		player_change_air_state(player, .Grounded)
	} else if input.action_is_pressed(input.acts.jump) && player.jumps_left > 0 {
		player_change_air_state(player, .Jumping)
	}
}

// all my homies be accelerating upwards, pushing against the force of gravity
// the actual velocity change happens in the transition, as it should only happen on one frame
player_jumping_air_state :: proc(player: ^Player, delta: f32) {
	// apply gravity
	player.velocity.y += player.attrs.jump_gravity * delta

	// TRANSITIONS
	if player.velocity.y > 0 {
		player_change_air_state(player, .Falling)
	}
}
