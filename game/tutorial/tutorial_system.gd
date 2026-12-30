class_name TutorialSystem
extends Node
## Teaches by hints that appear when they help and vanish once the player has done the thing.
## Nothing here pauses or blocks the game. A play system, so sandboxes stay quiet.
## See docs/features/tutorial.md.

signal shown_changed(lesson: TutorialLesson)

const GROUP: StringName = &"tutorial_system"
const SECTION: StringName = &"tutorial"
const SETTING: StringName = &"setting.interface.tutorial"

var situations: TutorialSituations = TutorialSituations.new()
var lessons: Array[TutorialLesson] = TutorialLesson.all()
## The lesson whose hint is on screen, or null.
var shown: TutorialLesson = null:
	set = _set_shown

var _over: Dictionary[StringName, bool] = {}
var _since_look: float = 0.0
var _rest: float = 0.0
var _tuning: TuningTable = Content.tuning(&"tutorial")


static func current(tree: SceneTree) -> TutorialSystem:
	return tree.get_first_node_in_group(GROUP) as TutorialSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)


func _physics_process(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null or HealthComponent.of(player).is_dead():
		shown = null
		return
	situations.track(player)
	for lesson: TutorialLesson in lessons:
		# As of the last look: the press may already have changed the situation, as the torch does.
		if lesson.goal == &"" and lesson.waited > 0.0 and lesson.is_pressed():
			finish(lesson.id)
	_since_look += delta
	if _since_look >= _tuning.number("look_seconds"):
		_look(_since_look)
		_since_look = 0.0


## Whether a lesson was learned, or shown for long enough.
func is_over(id: StringName) -> bool:
	return _over.has(id)


func finish(id: StringName) -> void:
	if _over.has(id):
		return
	_over[id] = true
	if shown != null and shown.id == id:
		shown = null
		_rest = _tuning.number("rest_seconds")


## Starts all lessons again.
func reset() -> void:
	_over.clear()
	for lesson: TutorialLesson in lessons:
		lesson.waited = 0.0
		lesson.shown_seconds = 0.0
	shown = null


func save_state() -> Dictionary:
	return {
		"over": _over.keys().map(func(id: StringName) -> String: return String(id)),
		"walked_m": situations.walked_m,
	}


func load_state(state: Dictionary) -> void:
	reset()
	for id: String in state["over"]:
		_over[StringName(id)] = true
	situations.walked_m = state["walked_m"] as float


## Finds the hint that helps most now. The order of the lessons is their importance.
func _look(seconds: float) -> void:
	_rest -= seconds
	if shown != null:
		shown.shown_seconds += seconds
		if shown.shown_seconds >= _tuning.number("give_up_seconds"):
			finish(shown.id)
	var best: TutorialLesson = null
	situations.begin_look()
	for lesson: TutorialLesson in lessons:
		if is_over(lesson.id):
			continue
		if lesson.goal != &"" and situations.holds(lesson.goal):
			finish(lesson.id)
			continue
		lesson.waited = lesson.waited + seconds if _applies(lesson) else 0.0
		if best == null and lesson.waited > lesson.wait_seconds:
			best = lesson
	situations.end_look()
	var is_quiet: bool = _rest > 0.0 and shown == null
	shown = best if Settings.is_on(SETTING) and not is_quiet else null


func _applies(lesson: TutorialLesson) -> bool:
	return (
		not is_over(lesson.id)
		and lesson.after.all(is_over)
		and situations.allows(lesson.moment)
		and situations.holds(lesson.situation)
	)


func _set_shown(lesson: TutorialLesson) -> void:
	if shown == lesson:
		return
	shown = lesson
	shown_changed.emit(lesson)
