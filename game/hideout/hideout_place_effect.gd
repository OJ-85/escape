extends ItemEffect
## Using the item sets up a fitting in front of the user. `params.fitting` names it.

var _fitting: StringName = &""


func extension_setup(params: Dictionary) -> void:
	_fitting = StringName(params["fitting"] as String)


## Says why not, because "it would do nothing" does not help the player.
func can_apply(user: Node, _amount: float) -> bool:
	var body: Node2D = user as Node2D
	if body == null or HideoutSystem.current(body.get_tree()) == null:
		return false
	var problem: StringName = HideoutFitting.problem_at(body, _spot(body), LevelBody.level_of(body))
	if problem != &"":
		Events.ui.toast_requested.emit(problem, {})
	return problem == &""


func apply(user: Node, _amount: float) -> void:
	var body: Node2D = user as Node2D
	var world: WorldRoot = WorldRoot.current(body.get_tree())
	var fitting: HideoutFitting = HideoutFitting.place(
		world, _fitting, _spot(body), LevelBody.level_of(body)
	)
	if fitting is HideoutLamp:
		(fitting as HideoutLamp).switch(true)
	elif fitting.def.load_w > 0.0:
		if not fitting.home().power.connect_load(fitting.load_id(), fitting.def.load_w):
			Events.ui.toast_requested.emit(&"hideout.power.overload", {})


func _spot(body: Node2D) -> Vector2:
	var reach: float = Units.m(Content.tuning(&"hideout").number("place.reach_m"))
	return body.global_position + Vector2.from_angle(body.global_rotation) * reach
