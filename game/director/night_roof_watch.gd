class_name NightRoofWatch
extends RefCounted
## Sees to it that a roof is an advantage and not a shelter. Whoever stays in one place up there
## is found: first by those who can climb, then by a hunter that comes for nobody else.

## Whether the infected of the night know that the player is up there.
var is_known: bool = false

var _anchor: Vector2 = Vector2.INF
var _seconds: float = 0.0
var _until_hunter: float = 0.0
var _tuning: TuningTable = Content.tuning(&"director")


## Called from dusk on, but hunters only come at night.
func tick(director: NightDirector, seconds: float) -> void:
	var player: Node2D = director.player()
	var is_up: bool = LevelBody.level_of(player) == Layers.Level.ROOF
	var reach: float = Units.m(_tuning.number("roof.one_place_m"))
	if not is_up or _anchor.distance_to(player.global_position) > reach:
		_anchor = player.global_position
		_seconds = 0.0
		is_known = false
		_until_hunter = _tuning.number("roof.hunter_after_s")
	if not is_up:
		return
	_seconds += seconds
	is_known = _seconds >= _tuning.number("roof.known_after_s")
	_until_hunter -= seconds
	if _until_hunter > 0.0 or not GameClock.is_night():
		return
	if director.attackers().size() >= _tuning.integer("spawn.live_limit"):
		return
	if _send_hunter(director, player):
		_until_hunter = _tuning.number("roof.again_after_s")


func _send_hunter(director: NightDirector, player: Node2D) -> bool:
	var enemy: StringName = hunter_on(GameClock.day())
	if enemy == &"":
		return false
	var at: Vector2 = director.entry_finder().find(player.global_position, director.random())
	if at == NightEntry.NOWHERE:
		return false
	var hunter: Infected = director.spawn(enemy, at, Layers.Level.STREET)
	var mind: NightjarBehaviour = hunter.behaviour as NightjarBehaviour
	if mind != null:
		mind.pack = NightjarPack.join(hunter)
		mind.pack.spot(player)
	else:
		hunter.perception.alert_to(player)
		hunter.set_state(Infected.State.CHASE)
	return true


## Who comes on a given day: the last of the list whose day has come, or nobody.
func hunter_on(day: int) -> StringName:
	var best_day: int = 0
	var best: StringName = &""
	var hunters: Dictionary = _tuning.table("roof")["hunters"]
	for from_day: String in hunters:
		if from_day.to_int() <= day and from_day.to_int() > best_day:
			best_day = from_day.to_int()
			best = StringName(hunters[from_day] as String)
	return best
