package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:strings"

BUILD_MANIFEST :: #load("manifest.json")
LINUX_TEMPLATE :: #load("platform_templates/linux_app.desktop")
DARWIN_TEMPLATE :: #load("platform_templates/mac_Info.plist")
WINDOWS_TEMPLATE :: #load("platform_templates/windows_app.rc")

LINUX_EXTENSION :: "desktop"
DARWIN_EXTENSION :: "plist"
WINDOWS_EXTENSION :: "rc"

FILLED_TEMPLATES_OUT :: "filled_templates"
ICON_FILES_OUT :: "icon_files"
RESIZED_IMAGES_OUT :: "icon_files/resized_images.iconset"
BUILD_OUT :: "../build"

Platform :: enum {
	Linux,
	Darwin,
	Windows,
}

Args :: struct {
	platform:      Platform,
	compiler_args: [dynamic]string,
}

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


	filled_template: string

	manifest_json, json_parse_err := json.parse(BUILD_MANIFEST)
	if json_parse_err != .None {
		fmt.eprintln("failed to parse json file:", json_parse_err)
		os.exit(1)
	}

	json_root := manifest_json.(json.Object)

	args := parse_args(context.temp_allocator)

	// fill out templates
	out_temp_file_name := strings.concatenate({FILLED_TEMPLATES_OUT, "/"}, context.temp_allocator)

	make_icons(args.platform, manifest_json)

	// fill templates
	switch args.platform {
	case .Linux:
		filled_template = fill_template(Platform.Linux, manifest_json, context.temp_allocator)
		out_temp_file_name = strings.concatenate(
			{out_temp_file_name, fmt.tprintf("%v.desktop", json_root["name"].(json.String))},
			context.temp_allocator,
		)

	case .Darwin:
		filled_template = fill_template(Platform.Darwin, manifest_json, context.temp_allocator)
		out_temp_file_name = strings.concatenate(
			{out_temp_file_name, "Info.plist"},
			context.temp_allocator,
		)

	case .Windows:
		filled_template = fill_template(Platform.Windows, manifest_json, context.temp_allocator)
		out_temp_file_name = strings.concatenate(
			{out_temp_file_name, "app.rc"},
			context.temp_allocator,
		)
	}

	write_err := os.write_entire_file(out_temp_file_name, filled_template)
	if write_err != nil {
		fmt.eprintln("couldn't create filled template file:", write_err)
	}

	build_app(args, manifest_json)

	// resource cleanup
	free_all(context.temp_allocator)
	json.destroy_value(manifest_json)

	// yayy :3 success :333
}

import "base:runtime"

@(require_results)
parse_args :: proc(alloc: runtime.Allocator) -> (args: Args) {
	args.platform = nil
	args.compiler_args = make([dynamic]string, alloc)

	help_text := "usage:\n\t--linux, --macos, --windows, : generate templates for the chosen platform\n\t-- : pass arguments to the compiler"

	if len(os.args) > 1 {
		if os.args[1] == "--help" {
			fmt.println(help_text)
			os.exit(0)
		}
	}

	in_compiler_args := false
	for arg in os.args[1:] {
		if in_compiler_args {
			append(&args.compiler_args, arg)
		} else if arg == "--" {
			in_compiler_args = true
		} else {
			switch arg {
			case "--linux":
				args.platform = Platform.Linux
			case "--macos":
				args.platform = Platform.Darwin
			case "--windows":
				args.platform = Platform.Windows
			case:
				fmt.eprintfln("unknown argument: %v (put compiler flags after --", arg)
				fmt.println(help_text)
				os.exit(1)
			}
		}
	}

	if args.platform == nil {
		if len(os.args) <= 1 {
			#partial switch ODIN_OS {
			case .Linux:
				args.platform = Platform.Linux
			case .Windows:
				args.platform = Platform.Windows
			case .Darwin:
				args.platform = Platform.Darwin
			}
		}
	}

	return args
}

// manifest_json here is the thing you get back from json.parse()
fill_template :: proc(
	platform: Platform,
	manifest_json: json.Value,
	alloc := context.allocator,
) -> (
	filled_template: string,
) {
	mkdir_err := os.mkdir_all(fmt.tprintf("%v/", FILLED_TEMPLATES_OUT))
	if mkdir_err != nil && mkdir_err != os.General_Error.Exist {
		fmt.eprintln("couldn't create filled template folder:", mkdir_err)
		os.exit(1)
	}

	template_data: []byte

	switch platform {
	case .Linux:
		template_data = LINUX_TEMPLATE

	case .Darwin:
		template_data = DARWIN_TEMPLATE

	case .Windows:
		template_data = WINDOWS_TEMPLATE
	}

	// get manifest.json and the useful data from it
	root := manifest_json.(json.Object)

	string_template := string(template_data)

	comma_version: string
	first_iteration := true
	for key, value in root {
		replacement_text: string
		#partial switch v in value {
		case json.String:
			replacement_text = v
		case json.Boolean:
			replacement_text = "true" if v else "false"
		}

		if key == "version" {
			version_string := strings.trim_prefix(value.(json.String), "v")
			if platform == Platform.Windows {
				comma_version, _ = strings.replace_all(version_string, ".", ",", alloc)
				new_string := []string{comma_version, ",0"}
				comma_version = strings.concatenate(new_string, alloc)

				if first_iteration {
					filled_template, _ = strings.replace_all(
						string_template,
						"{{version_commas}}",
						comma_version,
						alloc,
					)
				} else {
					filled_template, _ = strings.replace_all(
						filled_template,
						"{{version_commas}}",
						comma_version,
						alloc,
					)
				}

				first_iteration = false
			}

			replacement_text = version_string
		}

		if first_iteration {
			filled_template, _ = strings.replace_all(
				string_template,
				fmt.tprintf("{{{{%v}}}}", key),
				replacement_text,
				alloc,
			)

			first_iteration = false
		} else {
			if key == "icon" {
				icon := root["icon"].(json.String)
				icon_no_ext := slashpath.name(icon)
				platform_icon: string

				switch platform {
				case .Darwin:
					platform_icon = strings.concatenate(
						{icon_no_ext, ".icns"},
						context.temp_allocator,
					)
				case .Windows:
					platform_icon = strings.concatenate(
						{icon_no_ext, ".ico"},
						context.temp_allocator,
					)
				case .Linux: // nothing needs to be done :3
				}

				filled_template, _ = strings.replace_all(
					filled_template,
					fmt.tprintf("{{{{%v}}}}", key),
					platform_icon,
					alloc,
				)
			} else {
				filled_template, _ = strings.replace_all(
					filled_template,
					fmt.tprintf("{{{{%v}}}}", key),
					replacement_text,
					alloc,
				)
			}
		}
	}

	return filled_template
}

import "core:path/slashpath"

// manifest_json here is the thing you get back from json.parse()
make_icons :: proc(platform: Platform, manifest_json: json.Value) {
	defer free_all(context.temp_allocator)

	IMAGE_SIZES :: []u16{16, 32, 48, 128, 256, 512, 1024}

	root := manifest_json.(json.Object)
	icon := root["icon"].(json.String)
	icon_no_ext := slashpath.name(icon)

	os.mkdir_all(RESIZED_IMAGES_OUT)

	// resize icon to all needed resolution sizes
	{
		magick_command := make([dynamic]string, context.temp_allocator)
		append(&magick_command, "magick", icon)

		for size, i in IMAGE_SIZES {
			// this is some bs
			image_sizes := IMAGE_SIZES

			if image_sizes[i] == 1024 {
				continue
			}

			out := fmt.tprintf("%v/icon_%vx%v.png", RESIZED_IMAGES_OUT, size, size)
			out_x2 := fmt.tprintf("%v/icon_%vx%v@2x.png", RESIZED_IMAGES_OUT, size, size)
			dimensions := fmt.tprintf("%vx%v", size, size)
			dimensions_x2 := fmt.tprintf("%vx%v", image_sizes[i + 1], image_sizes[i + 1])

			append(
				&magick_command,
				"(",
				"-clone",
				"0",
				"-resize",
				fmt.tprintf("%v>", dimensions),
				"-write",
				out,
				"+delete",
				")",
			)

			append(
				&magick_command,
				"(",
				"-clone",
				"0",
				"-resize",
				fmt.tprintf("%v>", dimensions_x2),
				"-write",
				out_x2,
				"+delete",
				")",
			)
		}
		append(&magick_command, "null:")

		magick_state, magick_stdout, magick_stderr, magick_err := os.process_exec(
			{
				// basically runs magick on the icon, and resizes it to all IMAGE_SIZES
				command = magick_command[:],
			},
			context.allocator,
		)
		defer delete(magick_stdout)
		defer delete(magick_stderr)

		if magick_err != nil {
			fmt.eprintln("couldn't launch magick (is it installed and in PATH?):", magick_err)
			os.exit(1)
		}
		if magick_state.exit_code != 0 {
			fmt.eprintln("magick failed:\n", string(magick_stderr))
			os.exit(1)
		}
	}

	switch platform {
	case .Darwin:
		icns_state, icns_stdout, icns_stderr, icns_err := os.process_exec({
				command = []string {
					"iconutil",
					"-c",
					"icns",
					RESIZED_IMAGES_OUT,
					"-o",
					strings.concatenate(
						{ICON_FILES_OUT, "/", icon_no_ext, ".icns"},
						context.temp_allocator,
					),
				},
			}, context.allocator)
		defer delete(icns_stdout)
		defer delete(icns_stderr)

		if icns_err != nil {
			fmt.eprintln("couldn't launch iconutil (is it installed and in PATH?):", icns_err)
			os.exit(1)
		}
		if icns_state.exit_code != 0 {
			fmt.eprintln("iconutil failed:\n", string(icns_stderr))
			os.exit(1)
		}

	case .Windows:
		out_ico := fmt.tprintf("%v/%v.ico", ICON_FILES_OUT, icon_no_ext)

		ico_state, ico_stdout, ico_stderr, ico_err := os.process_exec(
			{
				command = []string {
					"magick",
					icon,
					"-define",
					"icon:auto-resize=256,128,64,48,32,16", // hardcoded, but whatever
					out_ico,
				},
			},
			context.allocator,
		)
		defer delete(ico_stdout)
		defer delete(ico_stderr)

		if ico_err != nil {
			fmt.eprintln("couldn't launch magick (is it installed and in PATH?):", ico_err)
			os.exit(1)
		}
		if ico_state.exit_code != 0 {
			fmt.eprintln("magick failed:\n", string(ico_stderr))
			os.exit(1)
		}

	case .Linux: // nothing needs to be done :3
	case:
		fmt.eprintln("os not supported")
		os.exit(1)
	}
}

build_app :: proc(args: Args, manifest_json: json.Value) {
	defer free_all(context.temp_allocator)

	mkdir_err := os.mkdir_all(BUILD_OUT)
	if mkdir_err != nil && mkdir_err != os.General_Error.Exist {
		fmt.eprintln("couldn't create build folder:", mkdir_err)
		os.exit(1)
	}

	root := manifest_json.(json.Object)
	app_name := root["name"].(json.String)
	exec_name := root["executable"].(json.String)
	icon := root["icon"].(json.String)
	icon_no_ext := slashpath.name(icon)

	compile_command := make([dynamic]string)
	defer delete(compile_command)
	append(&compile_command, "odin", "build", "../src/")

	darwin_arm_dot_app_path := strings.concatenate(
		{BUILD_OUT, "/macos-arm64/", exec_name, ".app"},
		context.temp_allocator,
	)

	switch args.platform {
	case .Linux:
		linux_exec_out := strings.concatenate({BUILD_OUT, "/linux-x86_64"}, context.temp_allocator)
		os.mkdir(linux_exec_out)

		append(
			&compile_command,
			strings.concatenate({"-out:", linux_exec_out, "/", exec_name}, context.temp_allocator),
			"-target:linux_amd64",
		)

		// add the .desktop in there too smile
		os.copy_file(
			strings.concatenate(
				{linux_exec_out, "/", app_name, ".desktop"},
				context.temp_allocator,
			),
			strings.concatenate(
				{FILLED_TEMPLATES_OUT, "/", app_name, ".desktop"},
				context.temp_allocator,
			),
		)

	// construct *.app
	case .Darwin:
		dot_app_contents := strings.concatenate(
			{darwin_arm_dot_app_path, "/Contents"},
			context.temp_allocator,
		)
		os.mkdir_all(strings.concatenate({dot_app_contents, "/MacOS"}, context.temp_allocator))
		os.mkdir_all(strings.concatenate({dot_app_contents, "/Resources"}, context.temp_allocator))

		// put *.icns in *.app/Contents/Resources/*.icns
		os.copy_file(
			strings.concatenate(
				{dot_app_contents, "/Resources/", icon_no_ext, ".icns"},
				context.temp_allocator,
			),
			strings.concatenate(
				{ICON_FILES_OUT, "/", icon_no_ext, ".icns"},
				context.temp_allocator,
			),
		)
		// put Info.plist in *.app/Contents/Info.plist
		os.copy_file(
			strings.concatenate({dot_app_contents, "/Info.plist"}, context.temp_allocator),
			strings.concatenate({FILLED_TEMPLATES_OUT, "/Info.plist"}, context.temp_allocator),
		)

		append(
			&compile_command,
			strings.concatenate(
				{"-out:", dot_app_contents, "/MacOS/", exec_name},
				context.temp_allocator,
			),
			"-target:darwin_arm64",
		)

	case .Windows:
		windows_exe_out := strings.concatenate(
			{BUILD_OUT, "/windows-x86_64"},
			context.temp_allocator,
		)
		os.mkdir(windows_exe_out)

		append(
			&compile_command,
			strings.concatenate(
				{"-out:", windows_exe_out, "/", exec_name, ".exe"},
				context.temp_allocator,
			),
			"-target:windows_amd64",
			strings.concatenate(
				{"-resource:", FILLED_TEMPLATES_OUT, "/app.rc"},
				context.temp_allocator,
			),
			"-subsystem:windows", // NOTE(steak): will have to change this if i implement console app support, but why would that need this???
		)

	case:
		fmt.eprintln("os not supported")
		os.exit(1)
	}

	compile_state, _, compile_stderr, compile_err := os.process_exec(
		{command = compile_command[:]},
		context.temp_allocator,
	)

	if compile_err != nil {
		fmt.eprintln(
			"couldn't launch launch odin (somehow???, is it installed and in PATH????):",
			compile_err,
		)
		os.exit(1)
	}
	if compile_state.exit_code != 0 {
		fmt.eprintln("compilation failed:\n", string(compile_stderr))
		os.exit(1)
	}

	// basic codesigning for mac
	if args.platform == .Darwin {
		sign_state, _, sign_stderr, sign_err := os.process_exec({
				command = []string {
					"codesign",
					"--force",
					"--deep",
					"--sign",
					"-",
					darwin_arm_dot_app_path,
				},
			}, context.temp_allocator)

		if sign_err != nil {
			fmt.eprintln(
				"couldn't launch launch odin (somehow???, is it installed and in PATH????):",
				sign_err,
			)
			os.exit(1)
		}
		if sign_state.exit_code != 0 {
			fmt.eprintln("compilation failed:\n", string(sign_stderr))
			os.exit(1)
		}
	}

	fmt.println("\ncompilation complete, check build/")
	return
}
