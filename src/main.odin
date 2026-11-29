package main

// allocation tracking deps
import "core:fmt"
import "core:mem"

import vmem "core:mem/virtual"

import rlh "rl_helpers"
import rl "vendor:raylib"

WINDOW_WIDTH :: 1280
WINDOW_HEIGHT :: 720
WINDOW_DIMS :: rl.Vector2{WINDOW_WIDTH, WINDOW_HEIGHT}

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

	// the actual arena for each frame
	frame_arena: vmem.Arena
	arena_err := vmem.arena_init_growing(&frame_arena)
	ensure(arena_err == nil) // should probably add an actual error check here
	// the thing you use to allocate to the frame_arena
	frame_alloc := vmem.arena_allocator(&frame_arena)

	// the base resolution is going to be 320x180 for pixel art
	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "shovel girl :p")
	rl.SetTargetFPS(60)

	// main game loop
	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground({100, 149, 237, 255})
		{
			delta := rl.GetFrameTime()

			discord := "freak yeahhhh"
			rlh.draw_centered_text(
				discord,
				WINDOW_WIDTH,
				WINDOW_HEIGHT,
				100.0,
				rl.RAYWHITE,
				frame_alloc,
			)
		}
		rl.EndDrawing()
		vmem.arena_free_all(&frame_arena)
	}

	// resource cleanup
	rl.CloseWindow()
	vmem.arena_destroy(&frame_arena)
}
