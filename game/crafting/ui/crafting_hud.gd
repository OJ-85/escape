class_name CraftingHud
extends PanelContainer
## What the player's hands are making, above the hotbar. Shown only while there is work.

const BOTTOM: int = 128
const BAR: Vector2 = Vector2(240.0, 8.0)

var _text: Label = UiKit.plain_label("", UiKit.CAPTION)
var _bar: ProgressBar = ProgressBar.new()


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rows: VBoxContainer = UiKit.column(6)
	add_child(rows)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_text)
	_bar.show_percentage = false
	_bar.custom_minimum_size = BAR
	_bar.max_value = 1.0
	_bar.add_theme_stylebox_override(&"fill", _style(&"accent"))
	_bar.add_theme_stylebox_override(&"background", _style(&"line"))
	rows.add_child(_bar)
	set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, BOTTOM
	)


func _process(_delta: float) -> void:
	var system: CraftingSystem = CraftingSystem.current(get_tree())
	visible = system != null and not system.hands().jobs.is_empty()
	if not visible:
		return
	var hands: CraftingStation = system.hands()
	var job: CraftingStation.Job = hands.jobs[0]
	var text: String = Localization.text(job.recipe.item_def().name_key)
	if hands.jobs.size() > 1:
		text += "  +%d" % (hands.jobs.size() - 1)
	var is_stopped: bool = hands.pause_minutes > 0.0
	_text.text = Localization.text(&"crafting.hud.stopped") if is_stopped else text
	_bar.value = job.done / job.recipe.minutes
	_bar.modulate.a = 0.4 if is_stopped else 1.0


func _style(colour: StringName) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = get_theme_color(colour, &"Palette")
	return style
