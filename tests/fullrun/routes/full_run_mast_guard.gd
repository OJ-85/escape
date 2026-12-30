class_name FullRunMastGuard
extends SignalDefender
## Holds the mast with whatever the run has left: the gun while it has shells, then by hand.

const ARM_REACH_M: float = 4.0

var _me: FullRunBot = null


func _init(me: FullRunBot, system: SignalSystem) -> void:
	_me = me
	super(me.bot, system)


func _shoot() -> void:
	var enemy: Node2D = _target()
	if enemy != null:
		await _me._fight(enemy)


## Without a gun there is no use in watching who is still out of reach.
func _target() -> Node2D:
	var enemy: Node2D = super()
	if enemy == null or _me._gun() != &"":
		return enemy
	var is_near: bool = enemy.global_position.distance_to(_me.here_now()) < Units.m(ARM_REACH_M)
	return enemy if is_near else null
