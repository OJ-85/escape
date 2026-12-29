class_name DenPanel
extends PanelContainer
## In the top left corner while the player is in a den: how restless the pack is.

const MARGIN: float = 40.0
const BAR_SIZE: Vector2 = Vector2(150.0, 10.0)

var _bar: ProgressBar = null
var _word: Label = null
var _fill: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
	position = Vector2(MARGIN, MARGIN)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	row.add_child(UiKit.label("dens.panel.pack", UiKit.CAPTION))
	_bar = ProgressBar.new()
	_bar.max_value = DenUnrest.MAX
	_bar.show_percentage = false
	_bar.custom_minimum_size = BAR_SIZE
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override(&"fill", _fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	_bar.add_theme_stylebox_override(&"background", back)
	row.add_child(_bar)
	_word = UiKit.plain_label("", UiKit.CAPTION)
	_word.custom_minimum_size.x = 90.0
	row.add_child(_word)
	_process(0.0)


func _process(_delta: float) -> void:
	var system: DenSystem = DenSystem.current(get_tree())
	visible = system != null and system.is_open() and not _is_quiet(system)
	# A boss has a display of its own, and is most of its pack.
	visible = visible and system.def.boss == &""
	if not visible:
		return
	_bar.value = system.unrest.value
	var word: StringName = mood(system.unrest)
	_word.text = Localization.text(StringName("dens.panel.%s" % word))
	var is_calm: bool = word == &"asleep"
	_fill.bg_color = get_theme_color(&"accent" if is_calm else &"danger", &"Palette")


## asleep, stirring or awake. At night nobody sleeps.
static func mood(unrest: DenUnrest) -> StringName:
	if unrest.is_awake or GameClock.is_night():
		return &"awake"
	var stirs_at: float = Content.tuning(&"dens").number("unrest.stirs_at")
	return &"stirring" if unrest.value >= stirs_at else &"asleep"


func _is_quiet(system: DenSystem) -> bool:
	return system.state_of(system.def.id).is_cleared
