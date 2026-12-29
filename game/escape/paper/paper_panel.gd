class_name PaperPanel
extends PanelContainer
## At the top of the screen while the player wears the uniform and somebody looks: how
## suspicious they are, and what to stop doing.

const MARGIN: float = 40.0
const BAR_SIZE: Vector2 = Vector2(190.0, 10.0)

var _bar: ProgressBar = null
var _word: Label = null
var _fill: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = MARGIN
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	_word = UiKit.plain_label("", UiKit.CAPTION)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_word)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = BAR_SIZE
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override(&"fill", _fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	_bar.add_theme_stylebox_override(&"background", back)
	column.add_child(_bar)
	_process(0.0)


func _process(_delta: float) -> void:
	var disguise: PaperDisguise = PaperDisguise.current(get_tree())
	visible = disguise != null and disguise.is_worn() and _is_news(disguise)
	if not visible:
		return
	_bar.value = disguise.suspicion
	_word.text = Localization.text(line_for(disguise))
	var is_calm: bool = disguise.fault == &"" and not disguise.is_blown()
	_fill.bg_color = get_theme_color(&"accent" if is_calm else &"danger", &"Palette")
	reset_size()


## What the panel says.
static func line_for(disguise: PaperDisguise) -> StringName:
	if disguise.is_blown():
		return &"paper.panel.blown"
	if disguise.fault != &"":
		return StringName("paper.panel.%s" % disguise.fault)
	return &"paper.panel.watched" if disguise.is_watched() else &"paper.panel.unwatched"


func _is_news(disguise: PaperDisguise) -> bool:
	return disguise.is_blown() or disguise.is_watched() or disguise.suspicion > 0.0
