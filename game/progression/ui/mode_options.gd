class_name ModeOptions
extends VBoxContainer
## The difficulty and the clock of a new game, below the slots to start it in.

const WIDTH: float = 860.0

var _about: Label = UiKit.label("", UiKit.CAPTION)


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", 8)
	var mode: RunMode = RunMode.current()
	var names: Array[StringName] = []
	for id: StringName in RunMode.MODES:
		names.append(StringName("progression.mode." + id))
	var modes: UiChoice = UiChoice.create(RunMode.MODES, names, mode.next_id)
	modes.chosen.connect(_on_mode_chosen)
	var clocks: UiChoice = UiChoice.create(
		[false, true], [&"progression.clock.on", &"progression.clock.open"], mode.next_open_clock
	)
	clocks.chosen.connect(func(value: Variant) -> void: mode.next_open_clock = value as bool)
	add_child(UiRow.create(&"progression.mode", [modes] as Array[Control]))
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_about)
	add_child(UiRow.create(&"progression.clock", [clocks] as Array[Control]))
	_show_about()


func _on_mode_chosen(value: Variant) -> void:
	RunMode.current().next_id = value as StringName
	_show_about()


func _show_about() -> void:
	_about.text = "progression.mode.%s.about" % RunMode.current().next_id
