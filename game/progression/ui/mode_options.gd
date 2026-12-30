class_name ModeOptions
extends VBoxContainer
## The difficulty and the clock of a new game, each with a line on what it means. Every new
## game begins with the usual choice, so that nobody starts a harder one without noticing.

const WIDTH: float = 1000.0

var _modes: UiChoice = null
var _clocks: UiChoice = null
var _about: Label = _caption()
var _clock_about: Label = _caption()


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", 8)
	var mode: RunMode = RunMode.current()
	mode.next_id = RunMode.STANDARD
	mode.next_open_clock = false
	var names: Array[StringName] = []
	for id: StringName in RunMode.MODES:
		names.append(StringName("progression.mode." + id))
	_modes = UiChoice.create(RunMode.MODES, names, mode.next_id)
	_modes.chosen.connect(_on_mode_chosen)
	_clocks = UiChoice.create(
		[false, true], [&"progression.clock.on", &"progression.clock.open"], mode.next_open_clock
	)
	_clocks.chosen.connect(_on_clock_chosen)
	add_child(UiRow.create(&"progression.mode", [_modes] as Array[Control]))
	add_child(_about)
	add_child(UiRow.create(&"progression.clock", [_clocks] as Array[Control]))
	add_child(_clock_about)
	_show_about()


## Asked before the run starts.
func start_question() -> UiConfirm:
	if RunMode.current().next_id != &"one_life":
		return null
	return UiConfirm.create(
		&"progression.one_life.title", &"progression.one_life.text", &"progression.one_life.start"
	)


## Shows a choice that was made elsewhere, such as by a run code.
func refresh() -> void:
	_modes.show_value(RunMode.current().next_id)
	_clocks.show_value(RunMode.current().next_open_clock)
	_show_about()


func _on_mode_chosen(value: Variant) -> void:
	RunMode.current().next_id = value as StringName
	_show_about()


func _on_clock_chosen(value: Variant) -> void:
	RunMode.current().next_open_clock = value as bool
	_show_about()


func _show_about() -> void:
	var mode: RunMode = RunMode.current()
	_about.text = "progression.mode.%s.about" % mode.next_id
	var clock: String = "open" if mode.next_open_clock else "on"
	_clock_about.text = "progression.clock.%s.about" % clock


static func _caption() -> Label:
	var label: Label = UiKit.label("")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
