package rl_helpers

import "base:runtime"
import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:strings"

import rl "vendor:raylib"

// designed to be used with aseprite and it's JSON exports for sprites sheets.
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
SpriteSheet :: struct {
	texture:                   rl.Texture2D,
	frame_width, frame_height: i32,
	frame_count:               i32,
	durations:                 [dynamic]i32,
	columns:                   i32,
}

sprite_sheet_make :: proc(texture_json_path: string, alloc: runtime.Allocator) -> SpriteSheet {
	// please speed i *need* this
	json_bytes, json_read_err := os.read_entire_file(texture_json_path, context.allocator)
	defer delete(json_bytes)
	ensure(
		json_read_err == os.ERROR_NONE,
		fmt.tprintln("could not find json file to make a sprite sheet:", texture_json_path),
	)

	texture_json, json_parse_err := json.parse(json_bytes)
	defer json.destroy_value(texture_json)
	ensure(json_parse_err == .None)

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

// this just destroys the dynamic data and the texture, you still have to manually free anything else
sprite_sheet_destroy :: proc(sheet: SpriteSheet) {
	rl.UnloadTexture(sheet.texture)
	delete(sheet.durations)
}

Animation2D :: struct {
	sheet:       SpriteSheet,
	first_frame: i32,
	frame_count: i32,
	duration:    i32,
	timer:       Timer,
}

animation_make :: proc(
	sheet: SpriteSheet,
	first_frame: i32 = 0,
	loop := true,
	time_scale := 1.0,
	autostart := true,
) -> Animation2D {
	ensure(sheet.frame_count > 0, "there are no frames in this animation")

	total_ms: i32
	for i in first_frame ..< sheet.frame_count {
		total_ms += sheet.durations[i]
	}

	return {
		sheet       = sheet,
		first_frame = first_frame,
		frame_count = sheet.frame_count - first_frame,
		timer       = timer_make(f64(total_ms) / 1000.0, time_scale, loop, autostart),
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
	animation: ^Animation2D,
	position: rl.Vector2,
	scale: f32 = 1.0,
	flip_x: bool = false,
	flip_y: bool = false,
	tint: rl.Color = rl.WHITE,
) {
	frame := animation_current_frame(animation)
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
