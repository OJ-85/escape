class_name AudioIdle
extends Node
## Lets infected and people who suspect nothing be heard now and then: a moan, a hum, somebody
## who talks to himself. So the player can tell by ear who waits behind a door.
##
## Speaks for enemies with a `sound_call`. Types with a behaviour that calls out have none.

## Calls draw ripples and simulations count them, so a seed has to give the same ones.
const STREAM: StringName = &"audio_idle"

var _tuning: TuningTable = Content.tuning(&"audio")
var _until_next: float = 0.0
## The one that spoke last lets the others go first.
var _last: int = 0


func _ready() -> void:
	_until_next = _pause()


func _physics_process(delta: float) -> void:
	_until_next -= delta
	if _until_next <= 0.0:
		_until_next = _pause()
		speak()


## One of those in reach makes its sound. Returns who, or null.
func speak() -> Node2D:
	var those: Array[Node2D] = speakers()
	if those.size() > 1:
		those = those.filter(func(one: Node2D) -> bool: return one.get_instance_id() != _last)
	if those.is_empty():
		return null
	var who: Node2D = those[Rng.stream(STREAM).randi_range(0, those.size() - 1)]
	_last = who.get_instance_id()
	Services.audio.play_on(_def_of(who).sound_call, who)
	return who


func speakers() -> Array[Node2D]:
	var result: Array[Node2D] = []
	var ears: Node2D = (Services.audio as AudioSystem).listener()
	if ears == null:
		return result
	var world: AudioWorld = get_parent() as AudioWorld
	var reach: float = Units.m(_tuning.number("idle.reach_m"))
	for group: StringName in [Groups.INFECTED, Groups.HUMAN]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var one: Node2D = node as Node2D
			if one == null or one.global_position.distance_to(ears.global_position) > reach:
				continue
			var def: EnemyDef = _def_of(one)
			if def == null or def.sound_call == &"" or world.hunts(one):
				continue
			var health: HealthComponent = HealthComponent.of(one)
			if health != null and not health.is_dead():
				result.append(one)
	return result


func _def_of(one: Node2D) -> EnemyDef:
	return one.get(&"def") as EnemyDef


func _pause() -> float:
	var random: RandomNumberGenerator = Rng.stream(STREAM)
	return random.randf_range(
		_tuning.number("idle.from_seconds"), _tuning.number("idle.to_seconds")
	)
