#+feature dynamic-literals

package input

import act_sys "../action_system"
import rl "vendor:raylib"

// main input system for the game
input_sys := act_sys.Input_System{}

// controller joystick deadzone (between 0.0 and 1.0)
stick_deadzone := 0.25

// declare, but not define binds on a global scale
Actions :: struct {
	move_left:  act_sys.Action_ID,
	move_right: act_sys.Action_ID,
	run:        act_sys.Action_ID,
	jump:       act_sys.Action_ID,
}

acts: Actions

// THIS IS WHERE THE BINDS ARE AT :speaking-head:
init_binds :: proc() {
	move_left_act := act_sys.Action {
		binds = {
			rl.KeyboardKey.LEFT,
			rl.GamepadButton.LEFT_FACE_LEFT,
			act_sys.Pad_Axis {
				axis      = rl.GamepadAxis.LEFT_X,
				direction = act_sys.Axis_Direction.Left,
				deadzone  = stick_deadzone,
			},
		},
	}
	acts.move_left = act_sys.action_register(&input_sys, move_left_act)

	move_right_act := act_sys.Action {
		binds = {
			rl.KeyboardKey.RIGHT,
			rl.GamepadButton.LEFT_FACE_RIGHT,
			act_sys.Pad_Axis {
				axis      = rl.GamepadAxis.LEFT_X,
				direction = act_sys.Axis_Direction.Right,
				deadzone  = stick_deadzone,
			},
		},
	}
	acts.move_right = act_sys.action_register(&input_sys, move_right_act)

	run_act := act_sys.Action {
		binds = {
			rl.KeyboardKey.LEFT_SHIFT,
			rl.GamepadButton.RIGHT_TRIGGER_2,
		},
	}
	acts.run = act_sys.action_register(&input_sys, run_act)

	jump_act := act_sys.Action {
		binds = {
			rl.KeyboardKey.Z,
			rl.GamepadButton.RIGHT_FACE_DOWN,
		},
	}
	acts.jump = act_sys.action_register(&input_sys, jump_act)
}
