package rl_helpers

import "core:math"
import rl "vendor:raylib"

// a simple timer to use with raylib. duration is in seconds
// preferably, use the `timer_new` proc to instantiate one
Timer :: struct {
	duration:   f64,
	elapsed:    f64,
	time_scale: f64,
	active:     bool,
	paused:     bool,
	repeat:     bool,
}

// makes and returns a new timer.
// duration is in seconds.
timer_make :: proc(
	duration: f64,
	repeat: bool = false,
	autostart: bool = false,
	time_scale: f64 = 1.0,
) -> Timer {
	timer := Timer {
		duration   = duration,
		elapsed    = .0,
		time_scale = time_scale,
		active     = false,
		paused     = false,
		repeat     = repeat,
	}

	if autostart {
		timer_activate(&timer)
	}

	return timer
}

// activates timer
timer_activate :: proc(timer: ^Timer, restart := false) {
	if timer.active && !restart {
		return
	}

	timer.active = true
	timer.paused = false
	timer.elapsed = 0.0
}

// deactivates a timer
timer_deactivate :: proc(timer: ^Timer) {
	timer.active = false
	timer.paused = false
}

// pauses timer
timer_pause :: proc(timer: ^Timer) {
	if timer.active {
		timer.paused = true
	}
}

// unpauses timer
timer_unpause :: proc(timer: ^Timer) {
	if timer.active {
		timer.paused = false
	}
}

// returns normalized progress between 0.0 and 1.0
timer_progress :: proc(timer: ^Timer) -> f64 {
	if timer.duration <= 0.0 {
		return 1.0 if timer.active else 0.0
	}

	return clamp(timer.elapsed / timer.duration, 0.0, 1.0)
}

// returns the amount of time remaining
timer_remaining :: proc(timer: ^Timer) -> f64 {
	if !timer.active {
		return 0.0
	}

	return max(0.0, timer.duration - timer.elapsed)
}

// updates the timer depending on the time scale of the timer and the global time scale.
// if both time scales are 1.0, time will pass regularly in seconds.
timer_update :: proc(timer: ^Timer, global_time_scale: f64 = 1.0) -> (complete: bool) {
	if !timer.active || timer.paused {
		return false
	}

	delta := f64(rl.GetFrameTime()) * timer.time_scale * global_time_scale
	timer.elapsed += delta

	// timer has finished
	if timer.elapsed >= timer.duration {
		if timer.repeat {
			timer.elapsed -= timer.duration
		} else {
			timer_deactivate(timer)
		}

		return true
	}

	// timer has not finished
	return false
}
