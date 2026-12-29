extends SceneTree
## Writes the fonts of the interface as plain font files, for the captions and the logo.
##   godot --headless --path . -s tools/release/demo/capture/export_fonts.gd -- <folder>

const FONTS: Array[String] = ["barlow_condensed_semibold", "barlow_regular", "barlow_semibold"]


func _init() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	for font_name: String in FONTS:
		var font: FontFile = load("res://assets/licensed/ui/%s.res" % font_name) as FontFile
		var file: FileAccess = FileAccess.open(
			folder.path_join(font_name + ".ttf"), FileAccess.WRITE
		)
		file.store_buffer(font.data)
		file.close()
	quit()
