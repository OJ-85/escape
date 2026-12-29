class_name CombatHands
extends Node
## Fights with whatever the player holds: the weapon in the hand decides the moves. An item
## without moves of its own leaves the bare fists.

var _player: Node = null


func _ready() -> void:
	_player = Components.entity_of(self)
	Events.items.equipped.connect(_on_equipped)
	Events.items.picked_up.connect(_on_picked_up)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	if inventory != null:
		_take(inventory.held())


## The moves for an item, from `held` in the tuning file, or the player's own.
static func moveset_for(stack: ItemStack) -> StringName:
	var tuning: TuningTable = CombatDamage.tuning()
	var bare: String = tuning.table("player")["moveset"]
	if stack == null:
		return StringName(bare)
	return StringName(tuning.table("held").get(String(stack.item_id), bare) as String)


func _on_equipped(entity: Node, slot: StringName, stack: ItemStack) -> void:
	if entity == _player and slot == InventoryComponent.HAND:
		_take(stack)


## A first weapon goes straight into the hand: nobody should meet an infected with it still in
## the backpack.
func _on_picked_up(entity: Node, stack: ItemStack) -> void:
	if entity != _player or ItemDef.of(stack).category != &"weapon":
		return
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	if not inventory.hotbar.is_empty():
		return
	for index: int in inventory.backpack.size():
		var carried: ItemStack = inventory.backpack.at(index)
		if carried != null and carried.item_id == stack.item_id:
			inventory.select(0)
			inventory.equip(inventory.backpack, index)
			return


func _take(stack: ItemStack) -> void:
	MeleeAttacker.of(_player).moveset = MeleeMoveset.tuned(moveset_for(stack))
	var input: MeleePlayerInput = MeleePlayerInput.of(_player)
	var def: ItemDef = ItemDef.of(stack)
	# The same button uses a bandage or a drink, and must not swing it as well.
	input.light_attack_taken = def != null and def.is_usable()
