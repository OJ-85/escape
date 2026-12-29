class_name FirstPlayableBed
extends Node2D
## A bed that skips to the next morning or night and saves the run. It stands in until the
## hideout feature (B6) brings safe sleep.

const PLACE: StringName = &"hideout.first_playable"

var _tuning: TuningTable = Content.tuning(&"first_playable")

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_child(Assets.sprite(&"sprite.world.bed"))
	_interactable.hold_seconds = _tuning.number("rest.hold_seconds")
	_interactable.interacted.connect(_on_interacted)


func _process(_delta: float) -> void:
	var until: String = "day" if _sleeps_until_morning() else "night"
	_interactable.prompt_key = StringName("first_playable.rest_until_" + until)


func _sleeps_until_morning() -> bool:
	return GameClock.phase() != GameClock.DAY


func _on_interacted(_actor: Node) -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).state in [Infected.State.CHASE, Infected.State.ATTACK]:
			Events.ui.toast_requested.emit(&"first_playable.not_safe", {})
			return
	var before: float = GameClock.total_minutes()
	var hour: String = "rest.morning_hour" if _sleeps_until_morning() else "rest.night_hour"
	GameClock.advance_to_hour(_tuning.number(hour))
	Events.hideout.slept.emit(PLACE, (GameClock.total_minutes() - before) / 60.0)
	Events.ui.toast_requested.emit(&"first_playable.rested", {})
