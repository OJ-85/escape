extends GutTest
## The defaults for a handheld and for a computer without a graphics card.

const DECK: Vector2 = Vector2(1280, 800)
## The height of a capital letter in Barlow, as a share of the font size.
const CAPITAL: float = 0.7
## What Valve asks for at 1280 x 800.
const LEAST_PIXELS: float = 9.0
const THEMES: Array[String] = [
	"res://game/ui/theme/base_theme.tres", "res://game/worldmap/world_map_theme.tres"
]

var _before: Dictionary[StringName, Variant] = {}


func before_each() -> void:
	for id: StringName in FlowMachine.HANDHELD.keys() + FlowMachine.SOFTWARE.keys():
		_before[id] = _def(id).default


func after_each() -> void:
	for id: StringName in _before:
		_def(id).default = _before[id]


func _def(id: StringName) -> SettingDef:
	return Content.registry(&"settings").get_def(id) as SettingDef


func test_every_default_is_one_that_the_setting_allows() -> void:
	for values: Dictionary[StringName, Variant] in [FlowMachine.HANDHELD, FlowMachine.SOFTWARE]:
		for id: StringName in values:
			assert_true(FlowSettings.is_valid(_def(id), values[id]), id)


func test_what_the_player_chose_counts_more() -> void:
	Settings.set_value(FlowMachine.SCALE, 0.9)
	FlowMachine.prefer(FlowMachine.HANDHELD)
	assert_eq(Settings.number(FlowMachine.SCALE), 0.9)
	Settings.reset_to_default(FlowMachine.SCALE)
	assert_eq(Settings.number(FlowMachine.SCALE), 1.3)


func test_drivers_that_draw_with_the_processor_are_known() -> void:
	assert_true(FlowMachine.draws_in_software("llvmpipe (LLVM 17.0.6, 256 bits)"))
	assert_true(FlowMachine.draws_in_software("ANGLE (Google, Vulkan (SwiftShader Device), 5.0)"))
	assert_true(FlowMachine.draws_in_software("Microsoft Basic Render Driver"))
	assert_false(FlowMachine.draws_in_software("AMD Custom GPU 0405 (radeonsi, vangogh)"))
	assert_false(FlowMachine.draws_in_software(""))


func test_the_notice_waits_for_the_first_run_and_comes_once() -> void:
	watch_signals(Events.ui)
	if not Events.app.flow_changed.is_connected(FlowMachine.warn_in_play):
		Events.app.flow_changed.connect(FlowMachine.warn_in_play)
	FlowMachine.warn_in_play(&"boot", &"menu")
	assert_signal_not_emitted(Events.ui, "toast_requested")
	FlowMachine.warn_in_play(&"loading", &"playing")
	assert_signal_emit_count(Events.ui, "toast_requested", 1)
	assert_false(Events.app.flow_changed.is_connected(FlowMachine.warn_in_play))


func test_the_smallest_letters_are_legible_on_a_steam_deck() -> void:
	var shrunk: float = minf(DECK.x / 1920.0, DECK.y / FlowSettings.LINES)
	var scale: float = FlowMachine.HANDHELD[FlowMachine.SCALE] as float * shrunk * CAPITAL
	for path: String in THEMES:
		var theme: Theme = load(path) as Theme
		for type: String in theme.get_font_size_type_list():
			for font: String in theme.get_font_size_list(type):
				var pixels: float = theme.get_font_size(font, type) * scale
				assert_gte(pixels, LEAST_PIXELS, "%s %s" % [type, font])
	assert_gte(ItemSlot.LABEL_SIZE * scale, LEAST_PIXELS, "amounts in the backpack")
	assert_gte(Content.tuning(&"ui").number("subtitles.size.small") * scale, LEAST_PIXELS)
