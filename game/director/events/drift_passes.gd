extends NightEvent
## A Drift comes out of the dark, passes close to the player and goes on. It only turns on
## those it sees, and a noise elsewhere draws it away.

var _from: Vector2 = Vector2.ZERO
var _left: int = 0
var _until_next: float = 0.0
var _first: Infected = null
var _is_routed: bool = false


func begin() -> bool:
	_from = director.entry_finder().find(director.player().global_position, director.random())
	if _from == NightEntry.NOWHERE:
		return false
	var extra: float = def.param("per_day") * GameClock.day()
	_left = roundi(minf(def.param("smallest") + extra, def.param("largest")))
	return true


func tick(delta: float) -> void:
	_until_next -= delta
	if _until_next > 0.0:
		return
	_until_next = def.param("gap_seconds")
	if _left <= 0:
		end()
		return
	_left -= 1
	var scatter: Vector2 = Vector2.from_angle(director.random().randf() * TAU) * Units.m(0.5)
	var body: Infected = director.spawn(DriftHorde.DEF, _from + scatter, Layers.Level.STREET)
	if _first == null:
		_first = body
	# It joins a horde with its first decision, a moment after it appears.
	if not _is_routed and is_instance_valid(_first):
		_give_route(DriftHorde.of(_first))


## Past the player at a small distance, and out on the other side.
func _give_route(horde: DriftHorde) -> void:
	if horde == null:
		return
	_is_routed = true
	horde.gather_seconds = _left * def.param("gap_seconds")
	var here: Vector2 = director.player().global_position
	var side: float = 1.0 if director.random().randf() < 0.5 else -1.0
	var past: Vector2 = _from.direction_to(here).orthogonal() * side * Units.m(def.param("pass_m"))
	horde.route = [here + past, here + (here - _from) + past]
