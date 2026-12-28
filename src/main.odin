package main

import "core:fmt"
import "core:mem"
import "core:os"
import "core:strings"

import vmem "core:mem/virtual"

import rlh "raylib_helpers"
import rl "vendor:raylib"

import act_sys "action_system"
import "input"
import mhps "movable_helpers"
import player_pack "player"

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
		defer vmem.arena_destroy(&sprite_arena)
		sprite_arena_err := vmem.arena_init_growing(&sprite_arena)
		ensure(sprite_arena_err == nil)

		// the thing you use to allocate to the frame_arena
		frame_alloc = vmem.arena_allocator(&frame_arena)

		// sprites :3
		sprite_alloc = vmem.arena_allocator(&sprite_arena)
	}

	// input setup
	input.init_binds()
	defer act_sys.input_system_destroy(&input.input_sys)

	// window setup
	rl.SetConfigFlags({.WINDOW_RESIZABLE})
	rl.InitWindow(window_width, window_height, "shovel girl :p")
	defer rlh.unload_all_textures()
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	viewport := rl.LoadRenderTexture(VIEWPORT_WIDTH, VIEWPORT_HEIGHT)
	defer rl.UnloadRenderTexture(viewport)
	rl.SetTextureFilter(viewport.texture, .POINT) // nearest neighbor, pixel art

	// GAME SETUP
	// font stuff
	font := rl.GetFontDefault()

	// set working directories
	rlh.set_raylib_asset_dir()
	set_odin_working_dir()

	// player stuff
	player := player_pack.player_make_default()
	player_sprite := rl.LoadTexture("assets/sprites/shovel-girl.png")
	defer rl.UnloadTexture(player_sprite)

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

			act_sys.input_update(&input.input_sys)

			// temporary for now, this'll probably all go into a big, separate procedure called player_update or something :p
			player_pack.player_draw(&player, player_sprite)
			player_pack.player_global_process(&player, delta)
			player_pack.player_input_process(&player, delta)
			// player_pack.player_state_process(&player, delta)
			player_pack.player_state_process_new(&player, delta)

			mhps.velocity_integrate(&player.position, player.velocity, delta)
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

		// resource free (per frame)
		vmem.arena_free_all(&frame_arena)
		vmem.arena_free_all(&sprite_arena)
	}

	// resource free (game close)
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
