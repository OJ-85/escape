extends Sandbox
## A yard for the infection: den air on the right, a crawler above, husks that only mind a
## player who is not yet one of them, and what helps in the backpack.

@export var kit: Dictionary[StringName, int] = {}


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for item: StringName in kit:
		inventory.give(ItemStack.create(item, kit[item]))
