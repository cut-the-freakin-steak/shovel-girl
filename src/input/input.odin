package input

import rl "vendor:raylib"

// keyboard keybind
Key_Bind :: struct {
	key: rl.KeyboardKey,
}

// gamepad/controller button
Pad_Button :: struct {
	button: rl.GamepadButton,
}

Axis_Direction :: enum i8 {
	Left  = -1,
	Right = 1,
	Up    = -1,
	Down  = 1,
}

// gamepad/controller axis
Pad_Axis :: struct {
	axis:       rl.GamepadAxis,
	direction:  Axis_Direction,
	deadzone:   f32,
	was_active: bool,
}

// mouse button binding
Mouse_Button :: struct {
	button: rl.MouseButton,
}

// any kind of input
Input_Source :: union {
	Key_Bind,
	Pad_Button,
	Pad_Axis,
	Mouse_Button,
}

// an action would be a collection of inputs, from any source
// the default Action_State is fine
Action :: struct {
	binds: [dynamic]Input_Source,
	state: Action_State,
}

// states that an `Action` can be in
Action_State :: struct {
	pressed:  bool,
	down:     bool,
	released: bool,
	up:       bool,
}

Action_ID :: distinct int

Input_System :: struct {
	actions: [dynamic]Action,
}

// erase all memory behind this input system
input_system_destroy :: proc(input: ^Input_System) {
	for &action in input.actions {
		delete(action.binds)
	}

	delete(input.actions)
	input^ = {}
}

// registers an action into a given Input_System's action array
register_action :: proc(input: ^Input_System, action: Action) -> Action_ID {
	action := action
	action.state.up = true

	// check if deadzone is in range, and if not, *make it.*
	for &bind in action.binds {
		#partial switch &type in bind {
		case Pad_Axis:
			type.deadzone = clamp(type.deadzone, 0.0, 1.0)
		}
	}

	append(&input.actions, action)

	return Action_ID(len(input.actions) - 1)
}

// IMPORTANT !!!!
// SHOULD RUN EVERY FRAME FOR INPUT TO WORK CORRECTLY
input_update :: proc(input: ^Input_System, gamepad_id: i32 = 0) {
	gamepad_available := rl.IsGamepadAvailable(gamepad_id)

	for &action in input.actions {
		action_update(&action, gamepad_id, gamepad_available)
	}
}

action_update :: proc(action: ^Action, gamepad_id: i32, gamepad_available: bool) {
	was_down := action.state.down
	action.state.pressed = false
	action.state.down = false

	// for every state, we check if it's already true, because checking compounds
	for &bind in action.binds {
		// check which kind of input each bind is
		switch &type in bind {
		case Key_Bind:
			action.state.pressed = action.state.pressed || rl.IsKeyPressed(type.key)
			action.state.down = action.state.down || rl.IsKeyDown(type.key)

		case Pad_Button:
			if gamepad_available {
				action.state.pressed =
					action.state.pressed || rl.IsGamepadButtonPressed(gamepad_id, type.button)
				action.state.down =
					action.state.down || rl.IsGamepadButtonDown(gamepad_id, type.button)
			}

		case Pad_Axis:
			// clean up disconnected gamepad stale axis state
			if !gamepad_available {
				type.was_active = false
				continue
			}

			// get how much the joystick is leaning into the wanted axis
			axis_value := rl.GetGamepadAxisMovement(gamepad_id, type.axis)

			active := axis_value * f32(type.direction) > type.deadzone

			action.state.pressed = action.state.pressed || (active && !type.was_active)
			action.state.down = action.state.down || active

			// update was_active with the current one, now that we've done calculations with it
			type.was_active = active

		case Mouse_Button:
			action.state.pressed = action.state.pressed || rl.IsMouseButtonPressed(type.button)
			action.state.down = action.state.down || rl.IsMouseButtonDown(type.button)
		}
	}

	// pretty simple :3
	action.state.released = was_down && !action.state.down
	action.state.up = !action.state.down
}


// ACTION STATE CHECKS

// check if an action is being pressed in the current frame
// for `Pad_Axis`, this will return `true` if the deadzone threshold is crossed from the center to the edge of the stick
action_is_pressed :: proc(input: Input_System, id: Action_ID) -> bool {
	return input.actions[id].state.pressed
}

// check if an action is being held down
// for `Pad_Axis`, this will return `true` if the stick is past the deadzone
action_is_down :: proc(input: Input_System, id: Action_ID) -> bool {
	return input.actions[id].state.down
}

// check if an action was just released
// for `Pad_Axis`, this will return `true` if the deadzone threshold is crossed from the edge to the center of the stick
action_is_released :: proc(input: Input_System, id: Action_ID) -> bool {
	return input.actions[id].state.released
}

// check if an action is not happening at all
// for `Pad_Axis`, this will return `true` if the stick is not past the deadzone
action_is_up :: proc(input: Input_System, id: Action_ID) -> bool {
	return input.actions[id].state.up
}
