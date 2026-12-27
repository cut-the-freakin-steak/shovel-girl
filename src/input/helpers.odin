package input

import act_sys "../action_system"

// wrappers, 'cause specifying input system every time i wanna check for a key is annoying

action_is_pressed :: proc(id: act_sys.Action_ID) -> bool {
	return act_sys.action_is_pressed(input_sys, id)
}

action_is_down :: proc(id: act_sys.Action_ID) -> bool {
	return act_sys.action_is_down(input_sys, id)
}

action_is_released :: proc(id: act_sys.Action_ID) -> bool {
	return act_sys.action_is_released(input_sys, id)
}

action_is_up :: proc(id: act_sys.Action_ID) -> bool {
	return act_sys.action_is_up(input_sys, id)
}
