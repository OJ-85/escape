class_name WorldMapNotePanel
extends PanelContainer
## Asks what to write at a spot of the map: a mark, and a few words if there is a keyboard.

signal stamped(stamp: StringName, text: String)
signal removed

const WIDTH: float = 400.0
const ICON: float = 40.0
const GAP: float = 44.0

var stamps: VBoxContainer = null
var words: LineEdit = LineEdit.new()

var _note: Dictionary = {}


## `note` is the one to change, or empty for a new one.
static func create(note: Dictionary) -> WorldMapNotePanel:
	var panel: WorldMapNotePanel = WorldMapNotePanel.new()
	panel._note = note
	return panel


func _ready() -> void:
	theme_type_variation = &"DialogPanel"
	custom_minimum_size.x = WIDTH
	var column: VBoxContainer = UiKit.column(10)
	add_child(column)
	var is_new: bool = _note.is_empty()
	var title: String = "worldmap.note.new" if is_new else "worldmap.note.edit"
	column.add_child(UiKit.label(title, UiKit.SECTION))
	words.placeholder_text = "worldmap.note.text"
	words.max_length = Content.tuning(&"worldmap").integer("notes.most_letters")
	words.text = _note.get("text", "")
	words.text_submitted.connect(
		func(_text: String) -> void: UiKit.first_focus(stamps).grab_focus()
	)
	# A gamepad cannot type, and would be caught in the field.
	words.visible = not UiService.current().is_gamepad()
	column.add_child(words)
	stamps = UiKit.column(2)
	column.add_child(stamps)
	for stamp: StringName in WorldMapRecord.STAMPS:
		_add_stamp(stamp)
	if not is_new:
		column.add_child(UiKit.button("worldmap.note.remove", removed.emit, UiKit.LIST_BUTTON))


## Next to a spot of the map, on the side with more room, and inside the view.
func place_beside(spot: Vector2) -> void:
	reset_size()
	var room: Vector2 = (get_parent() as Control).size
	var x: float = spot.x + GAP
	if spot.x > room.x / 2.0:
		x = spot.x - GAP - size.x
	position = Vector2(x, spot.y - size.y / 2.0).clamp(
		Vector2.ZERO, (room - size).max(Vector2.ZERO)
	)


func _add_stamp(stamp: StringName) -> void:
	var button: Button = UiKit.button(
		"worldmap.stamp." + stamp,
		func() -> void: stamped.emit(stamp, words.text),
		UiKit.LIST_BUTTON
	)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var icon: Control = Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.draw.connect(
		func() -> void:
			var at: Vector2 = Vector2(button.size.x - ICON * 0.8, button.size.y / 2.0)
			var ink: Color = get_theme_color(&"accent", &"Palette")
			WorldMapView.draw_stamp(icon, stamp, at, 11.0, ink)
	)
	button.add_child(icon)
	stamps.add_child(button)
