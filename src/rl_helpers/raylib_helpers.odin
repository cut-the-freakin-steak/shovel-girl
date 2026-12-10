package rl_helpers

import "core:strings"

import rl "vendor:raylib"

// TEXT RELATED
// ------------------------------------------------------------

center_of_text :: proc(text: string, font_size: i32, alloc := context.allocator) -> rl.Vector2 {
	cstring_text := strings.clone_to_cstring(text, alloc)

	default_font_size: i32 = 10
	font_size := font_size
	if font_size < default_font_size {
		font_size = default_font_size
	}
	spacing := font_size / default_font_size
	text_measure := rl.MeasureTextEx(
		rl.GetFontDefault(),
		cstring_text,
		f32(font_size),
		f32(spacing),
	)

	return text_measure / 2
}

center_of_text_ex :: proc(
	font: rl.Font,
	text: string,
	font_size: f32,
	spacing: f32,
	alloc := context.allocator,
) -> rl.Vector2 {
	cstring_text := strings.clone_to_cstring(text, alloc)
	text_measure := rl.MeasureTextEx(font, cstring_text, font_size, spacing)

	return text_measure / 2
}

draw_centered_text :: proc(
	text: string,
	pos_x, pos_y: i32,
	font_size: i32,
	color: rl.Color,
	alloc := context.allocator,
) {
	cstring_text := strings.clone_to_cstring(text, alloc)

	default_font_size: i32 = 10
	font_size := font_size
	if font_size < default_font_size {
		font_size = default_font_size
	}
	spacing := font_size / default_font_size
	text_measure := rl.MeasureTextEx(
		rl.GetFontDefault(),
		cstring_text,
		f32(font_size),
		f32(spacing),
	)

	rl.DrawText(
		cstring_text,
		(pos_x / 2) - i32(text_measure.x / 2),
		(pos_y / 2) - i32(text_measure.y / 2),
		font_size,
		color,
	)
}

draw_centered_text_ex :: proc(
	font: rl.Font,
	text: string,
	pos: rl.Vector2,
	font_size: f32,
	spacing: f32,
	tint: rl.Color,
	alloc := context.allocator,
) {
	cstring_text := strings.clone_to_cstring(text, alloc)
	text_measure := rl.MeasureTextEx(font, cstring_text, font_size, spacing)

	rl.DrawTextEx(font, cstring_text, rl.Vector2 {
			(pos.x / 2) - (text_measure.x / 2),
			(pos.y / 2) - (text_measure.y / 2),
		}, font_size, spacing, tint)
}

draw_centered_text_pro :: proc(
	font: rl.Font,
	text: string,
	pos: rl.Vector2,
	origin: rl.Vector2,
	rotation: f32,
	font_size: f32,
	spacing: f32,
	tint: rl.Color,
	alloc := context.allocator,
) {
	cstring_text := strings.clone_to_cstring(text, alloc)
	size := rl.MeasureTextEx(font, cstring_text, font_size, spacing)
	// where the text's top-left would sit if centered, plus the pivot offset
	// NOTE(steak): not exactly sure how this works, but i kinda get the concept, i guess
	new_pos := pos / 2 - size / 2 + origin

	rl.DrawTextPro(font, cstring_text, new_pos, origin, rotation, font_size, spacing, tint)
}

// ------------------------------------------------------------

// TEXTURE CACHING
// ------------------------------------------------------------

texture_cache: map[string]rl.Texture2D

load_texture_cached :: proc(path: string) -> rl.Texture2D {
	if texture, ok := texture_cache[path]; ok {
		return texture
	}

	texture := rl.LoadTexture(strings.clone_to_cstring(path, context.temp_allocator))
	if texture.id == 0 { 	// failed to load texture
		return texture
	}

	texture_cache[strings.clone(path)] = texture

	return texture
}

unload_all_textures :: proc() {
	for path, texture in texture_cache {
		rl.UnloadTexture(texture)
		delete(path)
	}
	delete(texture_cache)

	texture_cache = nil
}

// ------------------------------------------------------------

// MISC
// ------------------------------------------------------------

set_raylib_asset_dir :: proc() {
	exec_dir := rl.GetApplicationDirectory()

	rl.ChangeDirectory(exec_dir)
	// juuust in case we're in a .app :3
	when ODIN_OS == .Darwin {
		if strings.contains(string(exec_dir), ".app/Contents/MacOS") {
			rl.ChangeDirectory("../Resources")
		}
	}
}

// ------------------------------------------------------------
