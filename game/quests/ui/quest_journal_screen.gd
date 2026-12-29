class_name QuestJournalScreen
extends UiPageScreen
## The journal on a screen of its own.

const DIM: float = 0.86


func _init() -> void:
	super()
	screen_id = &"journal"
	title_key = &"quests.journal.title"
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.022, 0.025, DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	move_child(dim, 0)


func _unhandled_input(event: InputEvent) -> void:
	if is_active() and event.is_action_pressed(&"journal"):
		get_viewport().set_input_as_handled()
		_back()
		return
	super(event)


func _body() -> Control:
	return QuestJournal.new()
