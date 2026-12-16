package rl_helpers

import "base:runtime"
import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:strings"

import rl "vendor:raylib"

// designed to be used with aseprite and it's JSON exports for sprite sheets.
// i love you aseprite <3
//
// use `sprite_sheet_make` to make it, pretty please
//
// this is assuming you use aseprite, and export the json with the sprite sheet with these settings:
// ```md
// LAYOUT:
// └- constraints: none
//
// BORDERS:
// ├- border/inner padding: 0
// └- spacing: 0
//
// OUTPUT:
// ├- output file: true
// └- json data: true
//    ├- dropdown: hash
//    └- meta:
//       ├- layers: true
//       ├- tags: true
//       ├- slices: true
//       ├- item filename: frame_{frame}
//       └- item tagname: {tag}
// ```
Sprite_Sheet :: struct {
	texture:                   rl.Texture2D,
	frame_width, frame_height: i32,
	frame_count:               i32,
	durations:                 [dynamic]i32,
	columns:                   i32,
}

sprite_sheet_make :: proc(texture_json_path: string, alloc: runtime.Allocator) -> Sprite_Sheet {
	// please speed i *need* this
	json_bytes, json_read_err := os.read_entire_file(texture_json_path, context.allocator)
	defer delete(json_bytes)
	ensure(
		json_read_err == os.ERROR_NONE,
		fmt.tprintln("could not find json file to make a sprite sheet:", texture_json_path),
	)

	texture_json, json_parse_err := json.parse(json_bytes)
	defer json.destroy_value(texture_json)
	ensure(json_parse_err == .None, fmt.tprintln("error while parsing json:", json_parse_err))

	// sprite sheet json
	root := texture_json.(json.Object)

	// sprite sheet texture
	image_string := root["meta"].(json.Object)["image"].(json.String)
	texture_path := strings.concatenate(
		{"assets/sprites/", image_string},
		allocator = context.temp_allocator,
	)

	texture := load_texture_cached(texture_path)

	// sprite sheet width and height for each frame
	frames := root["frames"].(json.Object)
	frame_count: i32 = 0
	durations := make([dynamic]i32, alloc)
	total_duration: i32

	for i in 0 ..< len(frames) {
		frame_count += 1
		frame_duration := i32(
			frames[fmt.tprintf("frame_%v", i)].(json.Object)["duration"].(json.Float),
		)
		total_duration += frame_duration

		append(&durations, frame_duration)
	}

	frame_width := i32(frames["frame_0"].(json.Object)["frame"].(json.Object)["w"].(json.Float))
	frame_height := i32(frames["frame_0"].(json.Object)["frame"].(json.Object)["h"].(json.Float))

	// amount of columns in the sprite sheet
	whole_sheet_width := i32(root["meta"].(json.Object)["size"].(json.Object)["w"].(json.Float))
	columns := whole_sheet_width / frame_width

	// yayyyy
	return {
		texture      = texture,
		frame_width  = frame_width,
		frame_height = frame_height,
		frame_count  = frame_count,
		durations    = durations,
		columns      = columns,
	}
}

Animation_2D :: struct {
	sheet:       Sprite_Sheet,
	first_frame: i32,
	frame_count: i32,
	duration_ms: i32,
	timer:       Timer,
}

animation2d_make :: proc(
	sheet: Sprite_Sheet,
	loop := true,
	time_scale := 1.0,
	autostart := true,
	first_frame: i32 = 0,
) -> Animation_2D {
	ensure(sheet.frame_count > 0, "there are no frames in this animation")

	total_ms: i32 = 0
	for i in first_frame ..< sheet.frame_count {
		total_ms += sheet.durations[i]
	}

	return {
		sheet       = sheet,
		first_frame = first_frame,
		frame_count = sheet.frame_count - first_frame,
		duration_ms = total_ms,
		timer       = timer_make(
			duration = f64(total_ms) / 1000.0,
			time_scale = time_scale,
			repeat = loop,
			autostart = autostart,
		),
	}
}

animation2d_update :: proc(
	animation: ^Animation_2D,
	global_time_scale := 1.0,
) -> (
	complete: bool,
) {
	return timer_update(&animation.timer, global_time_scale)
}

animation2d_restart :: proc(animation: ^Animation_2D) {
	timer_activate(&animation.timer)
}

animation2d_current_frame :: proc(animation: ^Animation_2D) -> i32 {
	i := i32(timer_progress(&animation.timer) * f64(animation.frame_count))
	return animation.first_frame + min(i, animation.frame_count - 1)
}

animation2d_draw :: proc(
	animation: ^Animation_2D,
	position: rl.Vector2,
	origin: rl.Vector2 = rl.Vector2{0, 0},
	scale: f32 = 1.0,
	flip_x: bool = false,
	flip_y: bool = false,
	tint: rl.Color = rl.WHITE,
) {
	frame := animation2d_current_frame(animation)
	fmt.println("current frame:", frame)
	src := rl.Rectangle {
		f32((frame % animation.sheet.columns) * animation.sheet.frame_width),
		f32((frame / animation.sheet.columns) * animation.sheet.frame_height),
		f32(animation.sheet.frame_width),
		f32(animation.sheet.frame_height),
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
		f32(animation.sheet.frame_width) * scale,
		f32(animation.sheet.frame_height) * scale,
	}

	rl.DrawTexturePro(animation.sheet.texture, src, dest, {0, 0}, 0.0, tint)
}
