package main

import rlh "rl_helpers"
import rl "vendor:raylib"

Player :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	state:    Player_State,
}

Player_State :: enum {
	Nothing,
	Walking,
	Running,
	Jumping,
}
