extends GutTest
## Codes that carry a seed from one player to another.


func _same(text: String, run_seed: int, mode: StringName, open_clock: bool) -> void:
	var code: ReplayCode = ReplayCode.read(text)
	assert_eq(code.kind, ReplayCode.Kind.CODE, text)
	assert_eq(code.run_seed, run_seed, text)
	assert_eq(code.mode, mode, text)
	assert_eq(code.has_open_clock, open_clock, text)


func test_a_code_brings_everything_back() -> void:
	assert_eq(ReplayCode.MODES.size(), RunMode.MODES.size())
	for mode: StringName in RunMode.MODES:
		assert_has(ReplayCode.MODES, mode)
		for run_seed: int in [0, 5, 3141592653, ReplayCode.LARGEST_SEED]:
			for open_clock: bool in [false, true]:
				var text: String = ReplayCode.text_of(run_seed, mode, open_clock)
				assert_eq(text.length(), 9)
				_same(text, run_seed, mode, open_clock)


## Codes have been passed on, so what one means can never change.
func test_a_code_from_the_first_version_keeps_its_meaning() -> void:
	_same("QD0E-CKC0", 3141592653, &"harsh", false)


func test_a_code_is_read_as_people_type_it() -> void:
	var text: String = ReplayCode.text_of(132, &"standard", false)
	assert_true(text.contains("0") and text.contains("1"), text)
	for typed: String in [
		text.to_lower(),
		"  %s " % text,
		text.replace("-", ""),
		text.replace("0", "O").replace("1", "l")
	]:
		if not typed.is_valid_int():
			_same(typed, 132, &"standard", false)


func test_one_wrong_character_is_noticed() -> void:
	var text: String = ReplayCode.text_of(3141592653, &"harsh", false)
	for index: int in text.length():
		if text[index] == "-":
			continue
		for letter: String in ReplayCode.LETTERS:
			if letter != text[index]:
				var wrong: String = text.left(index) + letter + text.substr(index + 1)
				assert_eq(ReplayCode.read(wrong).kind, ReplayCode.Kind.BROKEN, wrong)


func test_words_and_numbers_are_seeds_too() -> void:
	assert_eq(ReplayCode.read("  ").kind, ReplayCode.Kind.EMPTY)
	var words: ReplayCode = ReplayCode.read("last train out")
	assert_eq(words.kind, ReplayCode.Kind.WORDS)
	assert_eq(words.run_seed, FlowService.seed_from_text("last train out"))
	assert_eq(ReplayCode.read("1234").run_seed, 1234)
	assert_eq(ReplayCode.read("12345678").run_seed, 12345678)


func test_a_seed_that_is_too_long_is_shown_as_a_number() -> void:
	var text: String = ReplayCode.text_of(-7, &"harsh", true)
	assert_eq(ReplayCode.read(text).run_seed, -7)
