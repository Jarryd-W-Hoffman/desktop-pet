extends SceneTree
## Renders art/icon.svg to a PNG for the app launcher: godot --headless -s tools/icon_png.gd -- out.png [size]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "icon.png"
	var size := int(args[1]) if args.size() > 1 else 256
	var img := Image.new()
	var err := img.load_svg_from_string(FileAccess.get_file_as_string("res://art/icon.svg"), size / 128.0)
	if err != OK or img.save_png(out) != OK:
		printerr("couldn't render the icon")
		quit(1)
		return
	quit()
