extends Sandbox
## Gives the player a weapon worth practising with.

@export var moveset: StringName = &"pipe"


func _ready() -> void:
	super()
	MeleeAttacker.of(player).moveset = MeleeMoveset.tuned(moveset)
