class_name CallerKnock
extends NightEvent
## A voice at the door of the hideout. It may be a survivor, or a Caller that stands outside and
## waits for the door to open. The player can find out first: a person changes the words, a
## window shows who stands there, and listening at the door tells for certain.

const LISTEN: PackedScene = preload("res://game/infected/types/caller/caller_listen.tscn")
const CALLER: StringName = &"enemy.caller"
const SPEAKER: StringName = &"caller.speaker"
const LINES: int = 3
const SIDES: Array[float] = [1.0, -1.0]

var is_caller: bool = false
var door: MapDoor = null
var caller: Infected = null

## The place in front of the door, on the outside.
var _outside: Vector2 = Vector2.ZERO
var _listen: CallerListen = null
var _until_knock: float = 0.0
var _knocks: int = 0
var _patience: float = 0.0


func begin() -> bool:
	var home: Node2D = NightSiege.home_around(director.player())
	for entrance: Node2D in NightSiege.entrances_of(home):
		var candidate: MapDoor = entrance as MapDoor
		if candidate != null and not candidate.is_open and not candidate.is_broken:
			door = candidate
	if door == null:
		return false
	is_caller = director.random().randf() < def.param("caller_share")
	_patience = def.param("patience_seconds")
	_outside = _outside_of(home.global_position)
	if is_caller and not _bring_caller():
		return false
	_listen = LISTEN.instantiate() as CallerListen
	var inwards: Vector2 = _outside.direction_to(door.global_position)
	var inside: Vector2 = door.global_position + inwards * Units.m(def.param("listen_m"))
	WorldRoot.current(director.get_tree()).spawn(_listen, inside, LevelBody.level_of(door))
	_listen.listened.connect(_on_listened)
	Events.world.door_changed.connect(_on_door_changed)
	return true


func tick(delta: float) -> void:
	if not is_instance_valid(door) or door.is_broken or (is_caller and not _is_caller_fit()):
		end()
		return
	_until_knock -= delta
	if _until_knock > 0.0:
		return
	if is_caller and not _is_caller_there():
		_patience -= delta
		if _patience <= 0.0:
			end()
		return
	_until_knock = def.param("every_seconds")
	if _knocks >= roundi(def.param("knocks")):
		_give_up()
		return
	var level: Layers.Level = LevelBody.level_of(door)
	Services.audio.play_at(&"sfx.world.knock", door.global_position, level)
	if is_caller:
		(caller.behaviour as CallerBehaviour).speak()
	else:
		_say(StringName("caller.survivor_%d" % (_knocks % LINES + 1)))
	_knocks += 1


func finish() -> void:
	if is_instance_valid(_listen):
		_listen.queue_free()
	if Events.world.door_changed.is_connected(_on_door_changed):
		Events.world.door_changed.disconnect(_on_door_changed)


func _bring_caller() -> bool:
	var at: Vector2 = director.entry_finder().find(_outside, director.random())
	if at == NightEntry.NOWHERE:
		return false
	caller = director.spawn(CALLER, at, LevelBody.level_of(door))
	(caller.behaviour as CallerBehaviour).wait_at(_outside, true)
	return true


## Of the two sides of the door the one that has the sky above it, or else the one further from
## the middle of the hideout.
func _outside_of(home: Vector2) -> Vector2:
	var is_upright: bool = door.marker != null and door.marker.text("axis") == "y"
	var across: Vector2 = Vector2.RIGHT if is_upright else Vector2.DOWN
	var best: Vector2 = door.global_position
	var best_score: float = -INF
	for side: float in SIDES:
		var place: Vector2 = door.global_position + across * side * Units.m(def.param("stand_m"))
		var score: float = Units.to_metres(place.distance_to(home))
		if not _is_indoors(place):
			score += 1000.0
		if score > best_score:
			best_score = score
			best = place
	return best


func _is_indoors(place: Vector2) -> bool:
	for node: Node in director.get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var shade: InteriorShade = node as InteriorShade
		if shade.level == LevelBody.level_of(door) and shade.covers(place):
			return true
	return false


## Alive, and not busy with somebody it has found on the way.
func _is_caller_fit() -> bool:
	if not is_instance_valid(caller) or caller.state == Infected.State.DEAD:
		return false
	return caller.state in [Infected.State.IDLE, Infected.State.DORMANT]


func _is_caller_there() -> bool:
	return caller.global_position.distance_to(_outside) <= Units.m(1.0)


func _give_up() -> void:
	if is_caller:
		var away: Vector2 = director.entry_finder().find(_outside, director.random())
		if away != NightEntry.NOWHERE:
			(caller.behaviour as CallerBehaviour).wait_at(away)
	else:
		_say(&"caller.survivor_leaves")
	end()


func _on_listened() -> void:
	var what: StringName = &"caller.listen.caller" if is_caller else &"caller.listen.survivor"
	Events.ui.toast_requested.emit(what, {})


func _on_door_changed(changed: Node, is_open: bool) -> void:
	if changed != door or not is_open or door.is_broken or is_over:
		return
	# A Caller needs no help from here: it springs at whoever stands in the doorway.
	if not is_caller:
		_say(&"caller.survivor_thanks")
		var gifts: Array = def.params["gifts"]
		var gift: String = gifts[director.random().randi() % gifts.size()]
		var stack: ItemStack = ItemStack.create(StringName(gift))
		var level: Layers.Level = LevelBody.level_of(door)
		ItemPickup.spawn(WorldRoot.current(director.get_tree()), stack, door.global_position, level)
	end()


func _say(what: StringName) -> void:
	Events.ui.subtitle_requested.emit(SPEAKER, what, def.param("line_seconds"))
