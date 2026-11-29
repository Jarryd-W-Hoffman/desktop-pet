extends SceneTree
## Renders an SVG to PNG for previewing art:
## godot --headless --path . -s tools/render_svg.gd -- art/giraffe.svg out.png [scale]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.new()
	var err := img.load_svg_from_string(FileAccess.get_file_as_string(a[0]), float(a[2]) if a.size() > 2 else 3.0)
	if err != OK:
		printerr("render failed: ", err)
		quit(1)
		return
	img.save_png(a[1])
	print("saved ", a[1], " ", img.get_size())
	quit()
