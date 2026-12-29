class_name TutorialLesson
extends RefCounted
## One thing the tutorial teaches, from the slot `tutorial_lessons`: what to press, and the
## situation in which it helps. See docs/features/tutorial.md.

const SLOT: StringName = &"tutorial_lessons"

var id: StringName = &""
var text_key: StringName = &""
## The buttons on the hint. Pressing any of them in the situation is what the lesson is about.
var actions: Array[StringName] = []
## A name that TutorialSituations knows. The hint shows only while it is true.
var situation: StringName = &""
## If set, the lesson is learned when this becomes true, and not by pressing a button.
var goal: StringName = &""
## Lessons that have to be over first.
var after: Array[StringName] = []
## When it may be said: `calm` while nobody hunts the player, `hunted` also then, but not
## during an attack on the home, and `any`.
var moment: StringName = &"calm"
## How long the situation has to last before the hint appears.
var wait_seconds: float = 0.0

## How long the situation has lasted, and how long the hint has been on screen in all.
var waited: float = 0.0
var shown_seconds: float = 0.0


static func all() -> Array[TutorialLesson]:
	var result: Array[TutorialLesson] = []
	for entry: ExtensionEntry in Extensions.entries(SLOT):
		var lesson: TutorialLesson = entry.create() as TutorialLesson
		if lesson != null:
			lesson.id = entry.id
			result.append(lesson)
	return result


func extension_setup(params: Dictionary) -> void:
	text_key = StringName(params["text_key"] as String)
	situation = StringName(params["situation"] as String)
	goal = StringName(params.get("goal", "") as String)
	moment = StringName(params.get("moment", "calm") as String)
	wait_seconds = params.get("wait_seconds", 0.0) as float
	for action: String in params.get("actions", []):
		actions.append(StringName(action))
	for lesson: String in params.get("after", []):
		after.append(StringName(lesson))


func is_pressed() -> bool:
	return actions.any(
		func(action: StringName) -> bool: return Input.is_action_just_pressed(action)
	)
