extends Node
## Prints the fingerprint of a seed and quits, for comparing two computers. Exported games can
## do it too: godot --headless --path . -- --sandbox=replay/print K7QF-2M9D

const MARK: String = "runprint "


func _ready() -> void:
	var words: Array = Array(OS.get_cmdline_user_args()).filter(
		func(word: String) -> bool: return not word.begins_with("--")
	)
	var code: ReplayCode = ReplayCode.read(" ".join(PackedStringArray(words)))
	for line: String in ReplayPrint.lines(code.run_seed):
		print(MARK + line)
	get_tree().quit()
