#+feature dynamic-literals

package input

import rl "vendor:raylib"

// main input system for the game
input_sys := Input_System{}

// controller joystick deadzone (between 0.0 and 1.0)
stick_deadzone := 0.25

// declare, but not define binds on a global scale
move_left: Action_ID
move_right: Action_ID
run: Action_ID
jump: Action_ID

// THIS IS WHERE THE BINDS ARE AT :speaking-head:
init_binds :: proc() {
	move_left_act := Action {
		binds = {
			rl.KeyboardKey.LEFT,
			rl.GamepadButton.LEFT_FACE_LEFT,
			Pad_Axis {
				axis      = rl.GamepadAxis.LEFT_X,
				direction = Axis_Direction.Left,
				deadzone  = stick_deadzone,
			},
		},
	}
	move_left = action_register(&input_sys, move_left_act)

	move_right_act := Action {
		binds = {
			rl.KeyboardKey.RIGHT,
			rl.GamepadButton.LEFT_FACE_RIGHT,
			Pad_Axis {
				axis      = rl.GamepadAxis.LEFT_X,
				direction = Axis_Direction.Right,
				deadzone  = stick_deadzone,
			},
		},
	}
	move_right = action_register(&input_sys, move_right_act)

	run_act := Action {
		binds = {
			rl.KeyboardKey.LEFT_SHIFT,
			rl.GamepadButton.RIGHT_TRIGGER_2,
		},
	}
	run = action_register(&input_sys, run_act)

	jump_act := Action {
		binds = {
			rl.KeyboardKey.Z,
			rl.GamepadButton.RIGHT_FACE_DOWN,
		},
	}
	jump = action_register(&input_sys, jump_act)
}
