extends GutTest
## The rules of the gallery that need no world: the failing lamps, the time to beat, the texts.

const SHARES: Array[float] = [0.8, 0.5, 0.25]
const LINES: int = 2


func after_each() -> void:
	RunMode.current().set_mode(RunMode.STANDARD)


func test_a_section_runs_down_only_once_somebody_is_in_it() -> void:
	var lamps: UnderCurrent = UnderCurrent.new(40.0)
	assert_eq(lamps.advance(100.0), [] as Array[StringName])
	assert_true(lamps.is_live(&"west"))
	lamps.start(&"west")
	assert_eq(lamps.advance(30.0), [] as Array[StringName])
	assert_almost_eq(lamps.share(&"west"), 0.25, 0.001)
	assert_eq(lamps.advance(30.0), [&"west"] as Array[StringName])
	assert_eq(lamps.advance(30.0), [] as Array[StringName], "it goes dark once")
	assert_true(lamps.is_live(&"east"), "the others are not touched")


func test_a_relay_gives_less_every_time() -> void:
	var gains: Array[float] = []
	var lamps: UnderCurrent = UnderCurrent.new(40.0)
	for _turn: int in 4:
		lamps.start(&"west")
		lamps.advance(1000.0)
		lamps.turn(&"west", SHARES)
		gains.append(lamps.share(&"west"))
	assert_eq(gains, [0.8, 0.5, 0.25, 0.25] as Array[float])


func test_a_relay_never_gives_more_than_the_lamps_hold() -> void:
	var lamps: UnderCurrent = UnderCurrent.new(40.0)
	lamps.bonus = 1.5
	lamps.turn(&"west", SHARES)
	assert_eq(lamps.share(&"west"), 1.0)
	lamps.advance(40.0)
	lamps.turn(&"west", SHARES)
	assert_almost_eq(lamps.share(&"west"), 0.75, 0.001, "a mechanic gets more out of it")


func test_the_lamps_are_saved() -> void:
	var lamps: UnderCurrent = UnderCurrent.new(40.0)
	lamps.turn(&"west", SHARES)
	lamps.advance(10.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(lamps.save_state()))
	var copy: UnderCurrent = UnderCurrent.new(40.0)
	copy.load_state(saved)
	assert_almost_eq(copy.share(&"west"), 0.75, 0.001)
	copy.advance(100.0)
	copy.turn(&"west", SHARES)
	assert_almost_eq(copy.share(&"west"), 0.5, 0.001, "it knows the turns too")


## A length of 100 metres. The scenario test runs the real way.
func test_the_time_to_beat_follows_the_difficulty() -> void:
	var par: Dictionary[StringName, float] = {}
	for mode: StringName in RunMode.MODES:
		par[mode] = UnderCollapse.par_seconds(Units.m(100.0), mode)
	assert_gt(par[&"story"], par[&"standard"] + 4.0)
	assert_gt(par[&"standard"], par[&"harsh"] + 2.0)
	assert_eq(par[&"standard"], par[&"one_life"])


func test_the_roof_is_slower_than_a_sprint_on_every_difficulty() -> void:
	var sprint: float = Content.tuning(&"player").number("sprint.speed_mps")
	for mode: StringName in RunMode.MODES:
		RunMode.current().set_mode(mode)
		assert_lt(UnderCollapse.mode_value("collapse.speed_mps"), sprint * 0.8, mode)


func test_no_line_blocks_the_screen() -> void:
	var seen: int = 0
	for each: ContentDef in Content.registry(DialogueDef.KIND).all():
		var def: DialogueDef = each as DialogueDef
		if not String(def.id).begins_with("dialogue.under."):
			continue
		for node: Dictionary in def.nodes:
			for line: Dictionary in node["lines"]:
				_check(line, LINES)
				seen += 1
			for choice: Dictionary in node.get("choices", []):
				_check(choice, 1)
	assert_gt(seen, 10)


func _check(said: Dictionary, most: int) -> void:
	var text: String = Localization.text(StringName(said["text_key"] as String))
	var font: Font = ThemeDB.get_project_theme().default_font
	var size: int = Content.tuning(&"ui").integer("subtitles.size.medium")
	var width: float = DialogueScreen.WIDTH
	var tall: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size).y
	assert_lte(roundi(tall / font.get_height(size)), most, text)
