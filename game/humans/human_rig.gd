class_name HumanRig
extends ArtRig
## The player's rig in other clothes, until people have painted art of their own (item B15).
## HumanGear draws what tells the types apart.

var _gear: HumanGear = null


func dress(enemy: EnemyDef, traits: HumanTraits) -> void:
	modulate = enemy.colour
	hold(&"hand_r", traits.holds)
	if _gear != null:
		_gear.free()
	_gear = HumanGear.new()
	_gear.kind = traits.gear
	_gear.light_mask = Layers.light_bit(LevelBody.level_of(self))
	socket(&"head").add_child(_gear)
	(socket(&"pack") as CanvasItem).visible = traits.gear == &"scavenger"


## The posture that fits what the person is doing.
func show_mood(human: Human) -> void:
	var is_aiming: bool = human.state == Human.State.FIGHT and human.gun != null
	set_stance(&"aim" if is_aiming else &"")


func _apply_level(level: Layers.Level) -> void:
	super(level)
	if _gear != null:
		_gear.light_mask = Layers.light_bit(level)
