extends Sandbox
## A shooting range: every weapon at hand, and things to use them on.

const GEAR: Dictionary[StringName, int] = {
	&"item.pistol": 1,
	&"item.shotgun": 1,
	&"item.rifle": 1,
	&"item.crossbow": 1,
	&"item.pistol_rounds": 48,
	&"item.shells": 24,
	&"item.rifle_rounds": 20,
	&"item.bolts": 10,
}


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for id: StringName in GEAR:
		var stack: ItemStack = ItemStack.create(id, GEAR[id])
		if ItemDef.of(stack).is_holdable():
			inventory.hotbar.add(stack)
		else:
			inventory.give(stack)
	Debug.execute("rounds")


## `slot` chooses the weapon, and `aim` raises it.
func golden_setup(params: Dictionary) -> void:
	InventoryComponent.of(player).select(int(params.get("slot", 0) as float))
	Debug.execute("rounds")
	super(params)
	if params.get("aim", false) as bool:
		Input.action_press(&"block")
		tree_exiting.connect(Input.action_release.bind(&"block"))
