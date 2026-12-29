class_name TutorialHint
extends PanelContainer
## The hint of the tutorial at the top of the screen: the button, and one line about it.

const TOP: float = 110.0
const GAP: int = 14
const FADE_SECONDS: float = 0.25

var _glyphs: HBoxContainer = UiKit.row(6)
var _text: Label = UiKit.label("")
var _system: TutorialSystem = null
## What is written now. It stays while the hint fades out.
var _lesson: TutorialLesson = null


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	var line: HBoxContainer = UiKit.row(GAP)
	line.add_child(_glyphs)
	line.add_child(_text)
	add_child(line)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	offset_top = TOP
	UiService.current().input_changed.connect(_fill)


func _process(delta: float) -> void:
	if _system == null:
		_system = TutorialSystem.current(get_tree())
		if _system == null:
			return
	var wanted: TutorialLesson = _system.shown
	if wanted != null and wanted != _lesson:
		_lesson = wanted
		_fill()
	var goal: float = 1.0 if wanted != null else 0.0
	modulate.a = move_toward(modulate.a, goal, delta / FADE_SECONDS)
	visible = modulate.a > 0.0


func _fill() -> void:
	if _lesson == null:
		return
	for old: Node in _glyphs.get_children():
		_glyphs.remove_child(old)
		old.queue_free()
	for action: StringName in _buttons():
		_glyphs.add_child(UiGlyph.create(action))
	_glyphs.visible = _glyphs.get_child_count() > 0
	_text.text = _lesson.text_key
	reset_size()


## A stick covers four actions, so a gamepad shows one button where a keyboard shows four.
func _buttons() -> Array[StringName]:
	var is_gamepad: bool = UiService.current().is_gamepad()
	if is_gamepad and _lesson.actions.size() > 1:
		return _lesson.actions.slice(0, 1)
	return _lesson.actions
