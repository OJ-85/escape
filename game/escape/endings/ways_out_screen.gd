class_name WaysOutScreen
extends UiPageScreen
## Every way a run can end, how often and how early it was reached, and its slides once more.
## An entry of the main menu, once there is something to show.

const WIDTH: float = 980.0


func _init() -> void:
	super()
	screen_id = &"ways_out"
	title_key = &"ways_out.title"


func is_available() -> bool:
	return EndingRecord.current().has_any()


func _body() -> Control:
	var rows: VBoxContainer = UiKit.column(8)
	rows.custom_minimum_size.x = WIDTH
	rows.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var record: EndingRecord = EndingRecord.current()
	for def: EndingDef in EndingDef.ways_out():
		var id: StringName = def.short_id()
		var is_known: bool = record.times(id) > 0
		var title: String = Localization.text(def.title_key if is_known else &"ways_out.unknown")
		var button: Button = UiSlotsScreen.save_button(title, _detail(id), _replay.bind(id))
		button.disabled = record.pages_of(id).is_empty()
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		rows.add_child(button)
	return rows


func _detail(id: StringName) -> String:
	var record: EndingRecord = EndingRecord.current()
	if record.times(id) == 0:
		return ""
	var facts: Dictionary = {"times": record.times(id), "day": record.best_day(id)}
	return Localization.text(&"ways_out.detail", facts)


func _replay(id: StringName) -> void:
	push(EndingReplayScreen.create(EndingRecord.current().pages_of(id)))
