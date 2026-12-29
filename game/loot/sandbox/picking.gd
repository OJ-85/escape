extends Sandbox
## The corner shop, whose door is locked, and a pocket full of lockpicks.


func _ready() -> void:
	super()
	InventoryComponent.of(player).give(ItemStack.create(LockpickSystem.LOCKPICK, 10))


## Shows the lock with one pin set and the pointer on its way.
func golden_setup(params: Dictionary) -> void:
	super(params)
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	for node: Node in find_children("*", "MapDoor", true, false):
		if (node as MapDoor).is_locked:
			(node as MapDoor).use(player)
	var system: LockpickSystem = LockpickSystem.current(get_tree())
	system.attempt.set_pin()
	system.set_physics_process(false)
