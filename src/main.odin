package main

import "core:os"
import "core:path/slashpath"
import "core:strings"
// allocation tracking deps
import "core:fmt"
import "core:math"
import "core:mem"

import vmem "core:mem/virtual"

import rlh "rl_helpers"
import rl "vendor:raylib"

// starting actual window resolution
window_width: i32 = 1280
window_height: i32 = 720
window_dims := rl.Vector2{f32(window_width), f32(window_height)}

// the resolution the game is going to be in
VIEWPORT_WIDTH :: 320
VIEWPORT_HEIGHT :: 180
VIEWPORT_DIMS :: rl.Vector2{VIEWPORT_WIDTH, VIEWPORT_HEIGHT}

integer_scaling := false

main :: proc() {
	// allocation tracking :3
	when ODIN_DEBUG {
		track_alloc: mem.Tracking_Allocator
		mem.tracking_allocator_init(&track_alloc, context.allocator)
		context.allocator = mem.tracking_allocator(&track_alloc)

		defer {
			if len(track_alloc.allocation_map) > 0 {
				fmt.eprintfln("=== %v allocations not freed: ===", len(track_alloc.allocation_map))
				for _, entry in track_alloc.allocation_map {
					fmt.eprintfln("- %v bytes @ %v", entry.size, entry.location)
				}
			}
			if len(track_alloc.bad_free_array) > 0 {
				fmt.eprintfln("=== %v bad frees: ===", len(track_alloc.bad_free_array))
				for entry in track_alloc.bad_free_array {
					fmt.eprintfln("- %p @ %v", entry.memory, entry.location)
				}
			}

			mem.tracking_allocator_destroy(&track_alloc)
		}
	}

	// arena tiime
	frame_arena: vmem.Arena
	sprite_arena: vmem.Arena

	frame_alloc: mem.Allocator
	sprite_alloc: mem.Allocator

	// arena inits
	{
		// the actual arena for each frame
		defer vmem.arena_destroy(&frame_arena)
		frame_arena_err := vmem.arena_init_growing(&frame_arena)
		ensure(frame_arena_err == nil) // should probably add an actual error check here

		// sprites and stuff
		defer vmem.arena_destroy(&frame_arena)
		sprite_arena_err := vmem.arena_init_growing(&sprite_arena)
		ensure(sprite_arena_err == nil)

		// the thing you use to allocate to the frame_arena
		frame_alloc = vmem.arena_allocator(&frame_arena)

		// sprites :3
		sprite_alloc = vmem.arena_allocator(&sprite_arena)
	}

	// window setup
	rl.SetConfigFlags({.WINDOW_RESIZABLE})
	rl.InitWindow(window_width, window_height, "shovel girl :p")
	defer rlh.unload_all_textures()
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	viewport := rl.LoadRenderTexture(VIEWPORT_WIDTH, VIEWPORT_HEIGHT)
	defer rl.UnloadRenderTexture(viewport)
	rl.SetTextureFilter(viewport.texture, .POINT) // nearest neighbor, pixel art

	// game setup
	set_raylib_asset_dir()
	set_odin_working_dir()
	font := rl.GetFontDefault()
	sprite_sheet := rlh.sprite_sheet_make("assets/sprites/json-data/line-thing.json", sprite_alloc)
	animation := rlh.animation_make(sprite_sheet)

	// main game loop
	for !rl.WindowShouldClose() {
		// update window info
		window_width, window_height = rl.GetScreenWidth(), rl.GetScreenHeight()
		window_dims = rl.Vector2{f32(window_width), f32(window_height)}

		dest_rect: rl.Rectangle
		// integer scaling (dest_rect initialized)
		{
			if integer_scaling {
				scale := max(
					1,
					min(window_width / VIEWPORT_WIDTH, window_height / VIEWPORT_HEIGHT),
				)
				// the dimensions of the rectangle we're gonna draw the game texture on
				dest_rect = rl.Rectangle {
					f32((window_width - VIEWPORT_WIDTH * scale) / 2),
					f32((window_height - VIEWPORT_HEIGHT * scale) / 2),
					f32(VIEWPORT_WIDTH * scale),
					f32(VIEWPORT_HEIGHT * scale),
				}
			} else {
				// make it a float baby
				scale := max(
					1.0,
					min(f32(window_width) / VIEWPORT_WIDTH, f32(window_height) / VIEWPORT_HEIGHT),
				)
				dest_rect = rl.Rectangle {
					(f32(window_width) - VIEWPORT_WIDTH * scale) / 2,
					(f32(window_height) - VIEWPORT_HEIGHT * scale) / 2,
					VIEWPORT_WIDTH * scale,
					VIEWPORT_HEIGHT * scale,
				}
			}
		}

		// yayyy, actually drawing gaaame
		rl.BeginTextureMode(viewport)
		rl.ClearBackground({100, 149, 237, 255}) // the iconic cornflower blue
		{
			delta := rl.GetFrameTime()
			time := rl.GetTime()

			rotation_speed: f32 = 4.0
			text := "freak yeahhhh"
			center_of_text := rlh.center_of_text_ex(font, text, 20.0, 1.5, frame_alloc)

			rlh.draw_centered_text_pro(
				font,
				text,
				{VIEWPORT_WIDTH, VIEWPORT_HEIGHT},
				center_of_text,
				15 * math.sin(f32(time) * rotation_speed), // sine wave !!!
				20.,
				1.5,
				rl.RAYWHITE,
				frame_alloc,
			)

			// rl.DrawTexture(sprite_sheet.texture, 100, 100, rl.WHITE)
			rlh.animation_draw(&animation, {0, 0})
			rlh.animation_update(&animation)
		}
		rl.EndTextureMode()

		// put drawings on window :3
		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)
		rl.DrawTexturePro(
			viewport.texture,
			{0, 0, VIEWPORT_WIDTH, -VIEWPORT_HEIGHT},
			dest_rect,
			{0, 0},
			0,
			rl.WHITE,
		)
		rl.EndDrawing()

		// resource free
		vmem.arena_free_all(&frame_arena)
		vmem.arena_free_all(&sprite_arena)
	}
}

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

set_odin_working_dir :: proc() {
	exec_dir, dir_err := os.get_executable_directory(context.allocator)
	defer delete(exec_dir)

	ensure(dir_err == os.ERROR_NONE, "executable directory (somehow) doesn't exist???")

	set_dir_err := os.set_working_directory(exec_dir)
	ensure(
		set_dir_err == os.ERROR_NONE,
		"couldn't set working directory for odin to executable directory",
	)

	// juuust in case we're in a .app :3 (again)
	when ODIN_OS == .Darwin {
		if strings.contains(exec_dir, ".app/Contents/MacOS") {
			set_dir_err = os.set_working_directory("../Resources")
			ensure(
				set_dir_err == os.ERROR_NONE,
				"couldn't set working directory for odin to executable directory 2",
			)
		}
	}
}
