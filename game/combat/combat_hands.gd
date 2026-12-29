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


## The moves for an item: those its weapon is like, or from `held` in the tuning file, or the
## player's own.
static func moveset_for(stack: ItemStack) -> StringName:
	var tuning: TuningTable = CombatDamage.tuning()
	var bare: String = tuning.table("player")["moveset"]
	if stack == null:
		return StringName(bare)
	var weapon: WeaponDef = WeaponDef.of(stack)
	if weapon != null and not weapon.moves.is_empty():
		return StringName(weapon.moves["like"] as String)
	return StringName(tuning.table("held").get(String(stack.item_id), bare) as String)


## The same, with what is special about this weapon.
static func moves_of(stack: ItemStack) -> MeleeMoveset:
	var moveset: MeleeMoveset = MeleeMoveset.tuned(moveset_for(stack))
	var weapon: WeaponDef = WeaponDef.of(stack)
	if weapon != null and not weapon.moves.is_empty():
		moveset.shape = weapon.shape()
		moveset.type = StringName(weapon.moves.get("type", String(moveset.type)) as String)
	return moveset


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
	MeleeAttacker.of(_player).moveset = moves_of(stack)
	var input: MeleePlayerInput = MeleePlayerInput.of(_player)
	var def: ItemDef = ItemDef.of(stack)
	# The same button uses a bandage or a drink, and must not swing it as well.
	input.light_attack_taken = def != null and def.is_usable()
