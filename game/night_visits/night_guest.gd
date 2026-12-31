class_name NightGuest
extends NightEvent
## Somebody comes to the door, knocks and wants something. The player can speak with them
## through the door, boarded or not, and answers in a conversation. Nobody has to open.

const SPOT: PackedScene = preload("res://game/encounters/encounter_spot.tscn")
const KNOCK: StringName = &"sfx.world.knock"

## Nothing is left to say.
var has_answer: bool = false

var _step: NightDoorstep = null
var _guest: Npc = null
var _spot: EncounterSpot = null
var _until_knock: float = 0.0
var _knocks: int = 0
var _leaving_seconds: float = 0.0


## The guest at the door now, or null.
static func current(tree: SceneTree) -> NightGuest:
	var night: NightDirector = NightDirector.current(tree)
	if night == null:
		return null
	for event: NightEvent in night.active_events:
		if event is NightGuest and not (event as NightGuest).has_answer:
			return event as NightGuest
	return null


func begin() -> bool:
	_step = NightDoorstep.of_home(NightSiege.home_around(director.player()))
	if _step == null:
		return false
	var at: Vector2 = director.entry_finder().find(_step.outside, director.random())
	if at == NightEntry.NOWHERE:
		return false
	var world: WorldRoot = WorldRoot.current(director.get_tree())
	_guest = Npc.create(StringName(def.params["npc"] as String))
	world.spawn(_guest, at, _step.level())
	_guest.go_to(_step.outside)
	_spot = SPOT.instantiate() as EncounterSpot
	_spot.dialogue = StringName(def.params["dialogue"] as String)
	_spot.prompt_key = &"night_visits.speak"
	_spot.is_wanted = func() -> bool: return _is_at_the_door() and not has_answer
	world.spawn(_spot, _step.inside, _step.level())
	_until_knock = def.param("patience_seconds")
	return true


func tick(delta: float) -> void:
	if has_answer or not _step.is_standing() or _is_guest_dead():
		_walk_off(delta)
		return
	_until_knock -= delta
	if _knocks == 0 and _is_at_the_door():
		_until_knock = 0.0
	if _until_knock > 0.0:
		return
	# Either nobody could get through to the door, or nobody opened.
	if _knocks == 0 and not _is_at_the_door() or _knocks >= roundi(def.param("knocks")):
		has_answer = true
		return
	_knocks += 1
	_guest.activity.knock()
	_until_knock = def.param("every_seconds")
	Services.audio.play_at(KNOCK, _step.door.global_position, _step.level())
	Events.ui.subtitle_requested.emit(
		_guest.def.name_key,
		StringName(def.params["knock_key"] as String),
		def.param("line_seconds")
	)


func finish() -> void:
	for node: Node2D in [_guest, _spot]:
		if is_instance_valid(node):
			node.queue_free()


## Called by the conversation once something was decided.
func send_away() -> void:
	has_answer = true


## Whoever was after the guest comes to the hideout instead.
func draw_enemies() -> void:
	var enemies: Array[StringName] = []
	for id: String in def.params.get("enemies", []):
		enemies.append(StringName(id))
	director.send(enemies)


func _walk_off(delta: float) -> void:
	if _leaving_seconds <= 0.0 and not _is_guest_dead():
		var away: Vector2 = director.entry_finder().find(_step.outside, director.random())
		if away != NightEntry.NOWHERE:
			_guest.go_to(away)
	_leaving_seconds += delta
	if _is_guest_dead() or _leaving_seconds >= def.param("leaving_seconds"):
		end()
	elif director.entry_finder().is_hidden(_guest.global_position):
		end()


func _is_at_the_door() -> bool:
	return (
		not _is_guest_dead() and _guest.global_position.distance_to(_step.outside) <= Units.m(1.5)
	)


func _is_guest_dead() -> bool:
	return not is_instance_valid(_guest) or HealthComponent.of(_guest).is_dead()
