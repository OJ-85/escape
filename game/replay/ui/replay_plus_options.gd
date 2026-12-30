class_name ReplayPlusOptions
extends VBoxContainer
## New Game Plus below the difficulty of a new game: which escape to take the skills from. Only
## for those who have escaped since the game began to remember skills.

const NOTHING: int = -1

var _about: Label = null
var _escapes: Array[ReplayRun] = []


func _ready() -> void:
	var service: ReplayService = ReplayService.current()
	service.next_carry = null
	_escapes = service.archive.escapes().slice(
		0, Content.tuning(&"replay").integer("archive.offered")
	)
	visible = not _escapes.is_empty()
	if not visible:
		return
	custom_minimum_size.x = ModeOptions.WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", 8)
	var values: Array[int] = [NOTHING]
	var names: Array[StringName] = [&"replay.plus.off"]
	for index: int in _escapes.size():
		values.append(index)
		names.append(StringName(_escapes[index].title()))
	var choice: UiChoice = UiChoice.create(values, names, NOTHING)
	choice.chosen.connect(_on_chosen)
	add_child(UiRow.create(&"replay.plus.title", [choice] as Array[Control]))
	_about = UiKit.plain_label("")
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_about)
	_show_about()


func _on_chosen(value: Variant) -> void:
	var index: int = value as int
	ReplayService.current().next_carry = _escapes[index] if index != NOTHING else null
	_show_about()


func _show_about() -> void:
	var from: ReplayRun = ReplayService.current().next_carry
	if from == null:
		_about.text = Localization.text(&"replay.plus.off.about")
		return
	var facts: Dictionary = {"count": from.perks.size(), "step": from.plus + 1}
	_about.text = Localization.text(&"replay.plus.on.about", facts)
