class_name CompanionTrail
extends RefCounted
## The way the player went: every climb, leap and ride in order, and a footprint each metre.
## Companions walk by themselves and repeat only the moves that walking cannot replace.
##
## Moves are numbered from the start of the world, so each companion keeps the number of the
## next one to repeat.

const MOST_MOVES: int = 100
const MOST_PRINTS: int = 80
## Further than this in one frame is no step.
const LEAP_M: float = 4.0
## For stairs and hatches into another place.
const WAY_SECONDS: float = 0.4
## Moves that lead nowhere that walking does not.
const PLAIN: Array[StringName] = [TraversalMove.SLIDE, TraversalMove.ROLL]


class Footprint:
	extends RefCounted
	var at: Vector2 = Vector2.ZERO
	var level: Layers.Level = Layers.Level.STREET
	## The number of the first move after it.
	var next_move: int = 0


## Rises when the player was taken somewhere, such as by a respawn. The trail begins anew.
var epoch: int = 0
var footprints: Array[Footprint] = []

var _moves: Array[TraversalMove] = []
## The number of the first move that is still kept.
var _first: int = 0
var _player: Node2D = null
var _at: Vector2 = Vector2.ZERO
var _level: Layers.Level = Layers.Level.STREET


## Whether a move leads further than a body can: into another place, such as a den.
static func is_far(done: TraversalMove) -> bool:
	return done.from.distance_to(done.to) > Units.m(LEAP_M) and done.kind == TraversalMove.CLIMB


## The number that the next move will get.
func end() -> int:
	return _first + _moves.size()


## Null when it is forgotten or has not happened yet.
func move(number: int) -> TraversalMove:
	if number < _first or number >= end():
		return null
	return _moves[number - _first]


## Call in every physics frame.
func record(player: Node2D) -> void:
	if player != _player:
		_begin(player)
		return
	var traversal: TraversalComponent = TraversalComponent.of(player)
	if traversal != null and traversal.is_moving():
		return
	var at: Vector2 = player.global_position
	var level: Layers.Level = LevelBody.level_of(player)
	if level != _level:
		# Through a way that is no traversal move, such as the stairs into a den.
		var way: TraversalMove = TraversalMove.create(TraversalMove.CLIMB, _at, at, _level)
		way.level_to = level
		if is_far(way):
			way.seconds = WAY_SECONDS
		_add(way)
	elif at.distance_to(_at) > Units.m(LEAP_M):
		_begin(player)
		return
	_at = at
	_level = level
	if footprints.is_empty() or footprints[-1].at.distance_to(at) >= Units.PER_METRE:
		_leave_print()


func _begin(player: Node2D) -> void:
	if player != _player:
		var traversal: TraversalComponent = TraversalComponent.of(player)
		if traversal != null:
			traversal.finished.connect(_on_finished)
	_player = player
	_at = player.global_position
	_level = LevelBody.level_of(player)
	_first = end()
	_moves.clear()
	footprints.clear()
	epoch += 1
	_leave_print()


func _on_finished(done: TraversalMove) -> void:
	_at = done.to
	_level = done.level_to
	if done.kind not in PLAIN:
		_add(done)
		_leave_print()


func _add(done: TraversalMove) -> void:
	_moves.append(done)
	if _moves.size() > MOST_MOVES:
		_moves.pop_front()
		_first += 1


func _leave_print() -> void:
	var footprint: Footprint = Footprint.new()
	footprint.at = _at
	footprint.level = _level
	footprint.next_move = end()
	footprints.append(footprint)
	if footprints.size() > MOST_PRINTS:
		footprints.pop_front()
