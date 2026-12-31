extends InfectedAmbusher
## Lies under cars and in grates and grabs the ankles of whoever steps too close. The grip slows
## its prey to a crawl and it bites until the prey dodges out of reach, or somebody staggers or
## kills it. Out in the open it is slow, so an eye on the ground beats it.

var _held: Node2D = null
var _hold_left: float = 0.0
var _until_bite: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	# Its prey must not stay slow when the crawler leaves the world.
	body.tree_exiting.connect(_let_go)


func wants_special(target: Node2D) -> bool:
	return body.perception.sees_target and can_attack(target)


func attack_animation() -> StringName:
	return &"grab" if is_special() else super()


func holds() -> Node2D:
	return _held if is_instance_valid(_held) else null


func _special_begins() -> void:
	var prey: Node2D = body.perception.valid_target()
	if prey == null or not _in_reach(prey, "grab_reach_m"):
		return
	_held = prey
	_hold_left = body.def.param("hold_seconds")
	_until_bite = 0.0
	CombatBody.add_speed_modifier(prey, _grip)


func _special_runs(delta: float) -> bool:
	_hold_left -= delta
	if holds() == null or body.perception.valid_target() != _held or _hold_left <= 0.0:
		return false
	if not _in_reach(_held, "hold_reach_m"):
		return false
	body.mover.face(_held.global_position)
	_until_bite -= delta
	if _until_bite <= 0.0:
		_until_bite = body.def.param("bite_seconds")
		body.strike()
		var look := body.rig() as InfectedCrawlerRig
		if look != null:
			look.bite(_until_bite)
	return true


func _special_ends() -> void:
	_let_go()


func _let_go() -> void:
	if holds() != null:
		CombatBody.remove_speed_modifier(_held, _grip)
	_held = null


## Factor on the speed of its prey.
func _grip() -> float:
	return body.def.param("hold_speed")


func _in_reach(prey: Node2D, reach: String) -> bool:
	var is_level: bool = LevelBody.level_of(prey) == LevelBody.level_of(body)
	return is_level and _distance_m(prey) <= body.def.param(reach)
