package player

import "../input"
import "core:fmt"

// AIR STATE PROCESSING

player_grounded_air_state :: proc(player: ^Player) {
	fmt.println("vro im grounded")
	// TEMP(steak): this will get removed when i actually do collisions, and make collisions stop stuff
	player.position.y = 120
	player.jumps_left = player.attr.max_jumps

	// TRANSITIONS
	if input.action_is_pressed(input.acts.jump) {
		player.air_state = .Jumping
	} else if player.velocity.y > 0 { 	// TODO(steak): when we get collisions up, we need to add a `collider_is_grounded` or something, and if not, then we transition to falling
		player.air_state = .Falling
	}
}

player_falling_air_state :: proc(player: ^Player, delta: f32) {
	fmt.println("aah im falling")
	player.velocity.y += FALL_GRAVITY * delta

	// don't go past terminal velocity
	if player.velocity.y > player.attr.terminal_vel {
		player.velocity.y = player.attr.terminal_vel
	}

	// TRANSITIONS

	// HACK(steak): make the state grounded when the player reaches this.
	// this will be amended when i finish working on collisions and add an actual floor
	if player.position.y > 120 {
		player.velocity.y = 0
		player.air_state = .Grounded
	} else if input.action_is_pressed(input.acts.jump) && player.jumps_left > 0 {
		player.air_state = .Jumping
	}
}

player_jumping_air_state :: proc(player: ^Player, delta: f32) {
	fmt.println("oh yeah im jumping")
	player.velocity.y = player.attr.jump_vel

	// TRANSITIONS
	if player.velocity.y > 0 {
		player.air_state = .Falling
	}
}
