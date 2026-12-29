class_name CreatureShadows
extends Node2D
## Long shadows behind the creatures nearest to the player, from the player's torch only. They
## have a light bit of their own, so the other lamps do not pay for them.

const LIGHT_BIT: int = 8
const GROUPS: Array[StringName] = [Groups.INFECTED, Groups.HUMAN]

var _pool: Array[LightOccluder2D] = []
var _tuning: TuningTable = Content.tuning(&"senses")


func _init() -> void:
	top_level = true


func _ready() -> void:
	for _count: int in _tuning.integer("creatures.shadows"):
		var occluder: LightOccluder2D = LightOccluder2D.new()
		occluder.occluder = OccluderPolygon2D.new()
		occluder.occluder.closed = false
		occluder.occluder_light_mask = LIGHT_BIT
		occluder.visible = false
		add_child(occluder)
		_pool.append(occluder)


## Each shadow starts behind its creature, so that the creature itself stays lit.
func cast(torch: TorchLight, level: Layers.Level) -> void:
	var casters: Array[Node2D] = []
	var is_wanted: bool = LightingSystem.shadow_quality() != LightingSystem.LOW
	if is_wanted and torch != null and torch.enabled and torch.shadow_enabled:
		casters = _nearest(torch, level)
	for index: int in _pool.size():
		var occluder: LightOccluder2D = _pool[index]
		occluder.visible = index < casters.size()
		if not occluder.visible:
			continue
		var caster: Node2D = casters[index]
		var half: float = Units.m(_tuning.number("creatures.shadow_half_m"))
		var away: Vector2 = torch.global_position.direction_to(caster.global_position)
		occluder.position = caster.global_position + away * half * 0.5
		occluder.rotation = away.angle()
		occluder.occluder.polygon = [
			Vector2(0.0, -half), Vector2(half * 0.6, 0.0), Vector2(0.0, half)
		]


func _nearest(torch: TorchLight, level: Layers.Level) -> Array[Node2D]:
	var from: Vector2 = torch.global_position
	var found: Array[Node2D] = []
	for group: StringName in GROUPS:
		for node: Node in get_tree().get_nodes_in_group(group):
			var creature: Node2D = node as Node2D
			# One that the player does not see must not give itself away by its shadow.
			if creature == null or creature.modulate.a < 0.5 or creature == torch.carrier:
				continue
			var is_lit: bool = torch.strength_at(creature.global_position) > 0.02
			if is_lit and LevelBody.level_of(creature) == level:
				found.append(creature)
	found.sort_custom(
		func(a: Node2D, b: Node2D) -> bool:
			var to_a: float = from.distance_squared_to(a.global_position)
			return to_a < from.distance_squared_to(b.global_position)
	)
	return found.slice(0, _pool.size())
