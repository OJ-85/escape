extends GutTest
## A shared seed gives the same regions and loot on another computer. A second copy of the game
## stands in for that computer: it shares no memory with this one, so anything that depends on
## where things lie in memory, or on what was asked before, shows up as a difference.

const SEED: int = 3141592653
const SANDBOX: String = "--sandbox=replay/print"
const MARK: String = "runprint "


func _of_another_game(text: String) -> PackedStringArray:
	var output: Array = []
	var arguments: PackedStringArray = ["--headless", "--path", ".", "--", SANDBOX, text]
	assert_eq(OS.execute(OS.get_executable_path(), arguments, output), 0)
	var lines: PackedStringArray = []
	for line: String in (output[0] as String).split("\n"):
		if line.begins_with(MARK):
			lines.append(line.trim_prefix(MARK))
	return lines


func test_two_copies_of_the_game_agree() -> void:
	# Another seed first, so that this copy has a past that the other one lacks.
	var other: PackedStringArray = ReplayPrint.lines(SEED + 1)
	var here: PackedStringArray = ReplayPrint.lines(SEED)
	assert_eq(here.size(), Content.registry(&"regions").size() + 2)
	var there: PackedStringArray = _of_another_game(
		ReplayCode.text_of(SEED, RunMode.STANDARD, false)
	)
	assert_eq(there, here)
	for index: int in here.size():
		assert_ne(other[index], here[index], "another seed is another state")


func test_looking_does_not_touch_the_run() -> void:
	Rng.seed_run(5)
	Rng.stream(&"loot").randf()
	var before: Dictionary = Rng.save_state()
	ReplayPrint.lines(SEED)
	assert_eq(Rng.save_state(), before)
