package rl_helpers

import "base:runtime"
import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:strings"

import rl "vendor:raylib"

// designed to be used with aseprite and it's JSON exports for sprites sheets.
// i love you aseprite <3
SpriteSheet :: struct {
	json:             json.Object,
	texture:          rl.Texture2D,
	frame_w, frame_h: i32,
	columns:          i32,
}

sprite_sheet_make :: proc(texture_json_path: string, alloc: runtime.Allocator) -> SpriteSheet {
	// please speed i *need* this
	json_bytes, json_read_err := os.read_entire_file(texture_json_path, alloc)
	assert(
		json_read_err == os.ERROR_NONE,
		fmt.tprintln("could not find json file to make a sprite sheet:", texture_json_path),
	)

	texture_json, json_parse_err := json.parse(json_bytes, allocator = alloc)
	assert(json_parse_err == .None)

	texture_json_root := texture_json.(json.Object)

	return {json = texture_json_root}
}

Animation2D :: struct {
	sheet:       SpriteSheet,
	first_frame: i32,
	frame_count: i32,
	timer:       Timer,
}

animation_make :: proc(
	sheet: SpriteSheet,
	first_frame: i32,
	frame_count: i32,
	fps: f64,
	loop := true,
	time_scale := 1.0,
	autostart := true,
) -> Animation2D {
	assert(fps > 0 && frame_count > 0, "neither fps nor frame count should be negative")
	return {
		sheet       = sheet,
		first_frame = first_frame,
		frame_count = frame_count,
		timer       = timer_make(f64(frame_count) / fps, time_scale, loop, autostart),
	}
}

animation_update :: proc(animation: ^Animation2D, global_time_scale := 1.0) -> (complete: bool) {
	return timer_update(&animation.timer, global_time_scale)
}

animation_restart :: proc(animation: ^Animation2D) {
	timer_activate(&animation.timer)
}

animation_current_frame :: proc(animation: ^Animation2D) -> i32 {
	i := i32(timer_progress(&animation.timer) * f64(animation.frame_count))
	return animation.first_frame + min(i, animation.frame_count - 1)
}

animation_draw :: proc(
	a: ^Animation2D,
	position: rl.Vector2,
	scale: f32 = 1.0,
	flip_x: bool = false,
	flip_y: bool = false,
	tint: rl.Color = rl.WHITE,
) {
	frame := animation_current_frame(a)
	src := rl.Rectangle {
		f32((frame % a.sheet.columns) * a.sheet.frame_w),
		f32((frame / a.sheet.columns) * a.sheet.frame_h),
		f32(a.sheet.frame_w),
		f32(a.sheet.frame_h),
	}

	if flip_x {
		src.width = -src.width
	}
	if flip_y {
		src.height = -src.height
	}

	dest := rl.Rectangle {
		position.x,
		position.y,
		f32(a.sheet.frame_w) * scale,
		f32(a.sheet.frame_h) * scale,
	}

	rl.DrawTexturePro(a.sheet.texture, src, dest, {0, 0}, 0.0, tint)
}
