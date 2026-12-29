class_name WorldMapScreen
extends UiScreen
## The unfolded map: look around, zoom, and write notes on it.

const SIDE_MARGIN: int = 60
const EDGE_MARGIN: int = 36

var view: WorldMapView = null
## Open while the player writes.
var note_panel: WorldMapNotePanel = null

var _service: WorldMapService = WorldMapService.current()


func _init() -> void:
	super()
	screen_id = &"map"
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.022, 0.025, UiPauseScreen.DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	move_child(dim, 0)


func _build() -> void:
	var margins: MarginContainer = UiKit.margins(SIDE_MARGIN, EDGE_MARGIN)
	content.add_child(margins)
	var column: VBoxContainer = UiKit.column(14)
	margins.add_child(column)
	column.add_child(_heading())
	view = WorldMapView.create(_service.plan, _service.record(), _service.player_cell())
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.chosen.connect(_write_at)
	column.add_child(view)
	column.add_child(_prompts())


func _heading() -> Control:
	var line: HBoxContainer = UiKit.row(24)
	var name_label: Label = UiKit.label(_service.plan.def.name_key, UiKit.HEADING)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var goal: String = _followed()
	if goal != "":
		var goal_label: Label = UiKit.plain_label(goal, UiKit.STRONG)
		goal_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		goal_label.size_flags_stretch_ratio = 2.0
		line.add_child(goal_label)
	var share: float = _service.record().explored_share(_service.plan.def.inner())
	var text: String = tr(&"worldmap.explored").format({"share": floori(share * 100.0)})
	line.add_child(UiKit.plain_label(UiClock.text(), UiKit.CAPTION))
	line.add_child(UiKit.plain_label(text, UiKit.CAPTION))
	return line


## What the double circle is about: the first open objective of the followed quest.
func _followed() -> String:
	var quests: QuestLog = QuestLog.current(get_tree())
	var progress: QuestProgress = null if quests == null else quests.progress_of(quests.tracked)
	if progress == null:
		return ""
	for line: Dictionary in QuestText.objectives(progress):
		if not line["done"]:
			return line["text"]
	return ""


func _prompts() -> Control:
	var line: HBoxContainer = UiKit.row(36)
	line.add_child(UiPrompt.create(&"ui_accept", &"worldmap.prompt.note"))
	var zoom: HBoxContainer = UiKit.row(UiPrompt.GAP)
	zoom.add_child(UiGlyph.create(&"ui_tab_previous"))
	zoom.add_child(UiPrompt.create(&"ui_tab_next", &"worldmap.prompt.zoom"))
	line.add_child(zoom)
	line.add_child(UiPrompt.create(&"ui_cancel", &"worldmap.prompt.close"))
	return line


func _unhandled_input(event: InputEvent) -> void:
	if is_active() and note_panel == null:
		for action: StringName in [&"ui_tab_previous", &"ui_tab_next"]:
			if event.is_action_pressed(action):
				get_viewport().set_input_as_handled()
				view.zoom_by(1.0 if action == &"ui_tab_next" else -1.0)
				return
		if event.is_action_pressed(&"map"):
			get_viewport().set_input_as_handled()
			Services.audio.play_ui(UiKit.SOUND_BACK)
			close()
			return
	super(event)


func _back() -> void:
	if note_panel != null:
		_stop_writing()
	else:
		close()


# --- Notes


func _write_at(cell: Vector2) -> void:
	if note_panel != null:
		_stop_writing()
		return
	var record: WorldMapRecord = _service.record()
	var index: int = record.note_near(cell, view.reach())
	var is_full: bool = record.notes.size() >= Content.tuning(&"worldmap").integer("notes.most")
	if index < 0 and is_full:
		Events.ui.toast_requested.emit(&"worldmap.note.full", {})
		return
	Services.audio.play_ui(UiKit.SOUND_ACCEPT)
	view.target = cell if index < 0 else record.notes[index]["cell"] as Vector2
	view.is_writing = true
	view.focus_mode = Control.FOCUS_NONE
	note_panel = WorldMapNotePanel.create({} if index < 0 else record.notes[index])
	note_panel.stamped.connect(_stamp.bind(index))
	note_panel.removed.connect(_remove.bind(index))
	view.add_child(note_panel)
	note_panel.place_beside(view.to_view(view.target))
	UiKit.first_focus(note_panel.stamps).grab_focus()


func _stamp(stamp: StringName, text: String, index: int) -> void:
	if index >= 0:
		_service.record().remove_note(index)
	_service.record().add_note(view.target, stamp, text)
	_stop_writing()


func _remove(index: int) -> void:
	_service.record().remove_note(index)
	_stop_writing()


func _stop_writing() -> void:
	note_panel.queue_free()
	note_panel = null
	view.is_writing = false
	view.focus_mode = Control.FOCUS_ALL
	view.grab_focus()
