extends InfectedSkirmisher
## Spits acid in an arc at the place where its prey will be, or at the door or barricade between
## them. The acid stays on the ground for a while. Walls stop it, and up close it is helpless.
## Once it has burnt its prey enough from one place it stops and comes closer, so nobody dies to
## one that stands out of reach behind a window.

const GLOB: StringName = &"throwable.acid_glob"

var _aim: Vector2 = Vector2.ZERO
## What acid has cost its prey since it last came closer.
var _burnt: float = 0.0
var _closes_in_until: float = -INF
var _seconds: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	Events.combat.entity_damaged.connect(_on_entity_damaged)


func act(delta: float) -> void:
	super(delta)
	_seconds += delta


func is_closing_in() -> bool:
	return _seconds < _closes_in_until


func keeps_distance() -> bool:
	return not is_closing_in()


func wants_special(target: Node2D) -> bool:
	if is_closing_in():
		return false
	var reach_m: float = body.def.param("spit_reach_m")
	var distance: float = _distance_m(target)
	if body.perception.sees_target:
		return distance <= reach_m and distance >= body.def.param("spit_nearest_m")
	var barrier: Node2D = barrier_towards(body.perception.last_known, reach_m)
	return barrier != null


func _special_begins() -> void:
	_aim_at_prey()
	cry("spit")
	var glob: WeaponThrown = WeaponThrown.launch(
		ThrowableDef.by_id(GLOB), body, _aim, body.def.team
	)
	if glob != null:
		glob.tree_exiting.connect(_on_landed.bind(glob))


func _on_entity_damaged(entity: Node, info: DamageInfo) -> void:
	if info.type != DamageInfo.ACID or entity != body.perception.valid_target():
		return
	if not entity is CharacterBody2D or is_closing_in():
		return
	_burnt += info.amount
	if _burnt >= body.def.param("burn_enough"):
		_burnt = 0.0
		_closes_in_until = _seconds + body.def.param("close_in_seconds")


func _aim_at_prey() -> void:
	_aim = body.perception.last_known
	var prey: Node2D = body.perception.valid_target()
	if not body.perception.sees_target:
		var barrier: Node2D = barrier_towards(_aim, body.def.param("spit_reach_m"))
		_aim = barrier.global_position if barrier != null else _aim
	elif prey is CharacterBody2D:
		_aim = prey.global_position
		_aim += (prey as CharacterBody2D).velocity * body.def.param("lead_seconds")


## A glob that is removed with its world leaves nothing behind.
static func _on_landed(glob: WeaponThrown) -> void:
	if glob.is_queued_for_deletion():
		var level: Layers.Level = LevelBody.level_of(glob)
		AcidPool.spill.call_deferred(glob.get_tree(), glob.global_position, level)
