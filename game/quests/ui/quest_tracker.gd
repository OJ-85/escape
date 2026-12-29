class_name QuestTracker
extends PanelContainer
## The followed quest and what is left to do, at the top left. Shows itself when something
## about it changes, unless a setting keeps it on or off.

const SETTING: StringName = &"setting.interface.quest_tracker"
const WIDTH: float = 420.0
const MARGIN: float = 32.0

var _lines: VBoxContainer = UiKit.column(4)
var _seconds_left: float = 0.0
var _tuning: TuningTable = Content.tuning(&"quests")


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(MARGIN, MARGIN)
	visible = false
	_lines.custom_minimum_size.x = WIDTH
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lines)
	var story: StoryEvents = StoryEvents.bus()
	story.tracked_changed.connect(func(_id: StringName) -> void: _wake())
	story.stage_changed.connect(_on_changed)
	Events.progress.objective_changed.connect(_on_changed)


func _process(delta: float) -> void:
	_seconds_left -= delta
	var mode: String = Settings.value(SETTING) as String
	var is_wanted: bool = mode == "always" or (mode == "auto" and _seconds_left > 0.0)
	var progress: QuestProgress = _tracked()
	if is_wanted and progress != null and not visible:
		_fill(progress)
	visible = is_wanted and progress != null
	# Wrapped lines know their height only after they were laid out once.
	reset_size()
	var fade: float = _tuning.number("tracker.fade_seconds")
	modulate.a = 1.0 if mode == "always" else clampf(_seconds_left / fade, 0.0, 1.0)


func _tracked() -> QuestProgress:
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests == null or quests.tracked == &"":
		return null
	return quests.progress_of(quests.tracked)


func _on_changed(quest_id: StringName, _part: StringName) -> void:
	var progress: QuestProgress = _tracked()
	if progress != null and progress.def.id == quest_id:
		_wake()


## Filled again when it is next drawn, so many changes at once cost nothing.
func _wake() -> void:
	_seconds_left = _tuning.number("tracker.seconds")
	visible = false


func _fill(progress: QuestProgress) -> void:
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	_lines.add_child(UiKit.label(progress.def.title_key, UiKit.SECTION))
	for line: Dictionary in QuestText.objectives(progress):
		var label: Label = QuestText.objective_label(line)
		label.custom_minimum_size.x = WIDTH
		_lines.add_child(label)
