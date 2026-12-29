class_name HumanVoices
extends RefCounted
## What people shout in a fight, as subtitles: it tells the player that somebody goes around or
## reloads. Lines are in content/text/humans.csv as `humans.<voice>.<what>_<number>`.

var _pause: float = 0.0
var _tuning: TuningTable = Content.tuning(&"humans")


func advance(delta: float) -> void:
	_pause -= delta


## Only near the player and not all at once.
func say(who: Human, what: StringName) -> void:
	var player: Node2D = who.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if _pause > 0.0 or player == null:
		return
	var reach: float = Units.m(_tuning.number("voices.hear_m"))
	if player.global_position.distance_to(who.global_position) > reach:
		return
	var lines: Dictionary = _tuning.table("voices.lines").get(String(who.traits.voice), {})
	var count: int = int(lines.get(String(what), 0) as float)
	if count == 0:
		return
	_pause = _tuning.number("voices.pause_s")
	# Not from the random stream of the fight, because where the player stands must not change it.
	var key: String = "humans.%s.%s_%d" % [who.traits.voice, what, randi_range(1, count)]
	Events.ui.subtitle_requested.emit(
		who.def.name_key, StringName(key), _tuning.number("voices.seconds")
	)
