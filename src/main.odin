package main

import "core:fmt"
import "core:mem"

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

			mem.tracking_allocator_destroy(&track_alloc)
		}
	}

	fmt.println("hellope")
	fmt.println("we got discord webhook integratiooon")
}
