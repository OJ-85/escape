class_name InventoryComponent
extends Node
## What an entity carries: a backpack, a hotbar and worn equipment.
##
## The selected hotbar slot is what the entity holds in its hand.

## Any stack moved, or the selection changed.
signal changed

const KEY: StringName = &"inventory"
## The slot name in Events.items.equipped for what is held.
const HAND: StringName = &"hand"
## The order of the slots in `equipment`.
const EQUIPMENT_SLOTS: Array[StringName] = [&"head", &"body", &"tool", &"light"]
const HEALING_TAG: StringName = &"healing"

var backpack: ItemGrid = null
var hotbar: ItemGrid = null
var equipment: ItemGrid = null
var selected: int = 0
## The stash beside a workbench, while the player works there. What it holds pays for work too.
var reach: ItemGrid = null

## The stacks last announced with Events.items.equipped, by slot.
var _announced: Dictionary[StringName, ItemStack] = {}


static func of(node: Node) -> InventoryComponent:
	return Components.find(node, KEY) as InventoryComponent


func _init() -> void:
	var tuning: TuningTable = Content.tuning(&"items")
	backpack = ItemGrid.new(tuning.integer("backpack.columns"), tuning.integer("backpack.rows"))
	hotbar = ItemGrid.new(tuning.integer("hotbar_slots"), 1)
	hotbar.accepts = _hotbar_accepts
	equipment = ItemGrid.new(EQUIPMENT_SLOTS.size(), 1)
	equipment.accepts = _equipment_accepts
	for grid: ItemGrid in grids():
		grid.changed.connect(_on_grid_changed)


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


## Everything carried, in the order items are looked for.
func grids() -> Array[ItemGrid]:
	return [hotbar, backpack, equipment]


# --- What is held and worn


## The stack in the hand, or null.
func held() -> ItemStack:
	return hotbar.at(selected)


## The stack worn in an equipment slot, or null.
func worn(slot: StringName) -> ItemStack:
	return equipment.at(EQUIPMENT_SLOTS.find(slot))


func select(index: int) -> void:
	selected = posmod(index, hotbar.size())
	_on_grid_changed()


## Puts an item in the hand or in its equipment slot, swapping with what is there.
func equip(grid: ItemGrid, index: int) -> bool:
	var def: ItemDef = ItemDef.of(grid.at(index))
	if def == null:
		return false
	if def.equip_slot != &"":
		return ItemGrid.move(grid, index, equipment, EQUIPMENT_SLOTS.find(def.equip_slot))
	if not def.is_holdable():
		return false
	if grid != hotbar:
		var target: int = selected
		if held() != null and hotbar.first_empty() >= 0:
			target = hotbar.first_empty()
		if not ItemGrid.move(grid, index, hotbar, target):
			return false
		index = target
	select(index)
	return true


## Puts a worn or held item into the backpack.
func stow(grid: ItemGrid, index: int) -> bool:
	return grid.transfer(index, backpack) > 0


# --- Getting, using and losing items


func count_of(id: StringName) -> int:
	return backpack.count_of(id) + hotbar.count_of(id)


## What can pay for work: everything carried, and what is within reach.
func at_hand(id: StringName) -> int:
	return count_of(id) + (reach.count_of(id) if reach != null else 0)


## Removes items for a cost, such as crafting: all of them, or none if there are too few.
## What the player carries goes first.
func spend(id: StringName, count: int) -> bool:
	if at_hand(id) < count:
		return false
	var left: int = count - backpack.remove(id, count)
	left -= hotbar.remove(id, left)
	if left > 0:
		reach.remove(id, left)
	return true


## Adds items and returns how many did not fit. Items already in the hotbar are topped up.
func give(stack: ItemStack) -> int:
	var rest: ItemStack = ItemStack.create(stack.item_id, stack.count, stack.state)
	rest.count = hotbar.add(rest, true)
	return backpack.add(rest) if rest.count > 0 else 0


## Like `give`, and announces it. Tells the player when something did not fit.
func pick_up(stack: ItemStack) -> int:
	var left: int = _receive(stack)
	if left > 0:
		_toast(&"items.full", stack)
	return left


## Takes a stack out of a container. What does not fit stays there.
func take_from(container: ItemGrid, index: int) -> void:
	var stack: ItemStack = container.at(index)
	if stack != null:
		container.take(index, stack.count - pick_up(stack))


## Takes everything that fits, with at most one message.
func take_all_from(container: ItemGrid) -> void:
	var rest: ItemStack = null
	for index: int in container.size():
		var stack: ItemStack = container.at(index)
		if stack == null:
			continue
		var left: int = _receive(stack)
		container.take(index, stack.count - left)
		if left > 0:
			rest = stack
	if rest != null:
		_toast(&"items.full", rest)


## Moves items between two slots by hand. Taking from a container counts as picking up.
func move(from: ItemGrid, index: int, to: ItemGrid, to_index: int, count: int = -1) -> bool:
	var stack: ItemStack = from.at(index)
	var before: int = stack.count if stack != null else 0
	if not ItemGrid.move(from, index, to, to_index, count):
		return false
	if from not in grids() and to in grids():
		var left: ItemStack = from.at(index)
		var kept: int = left.count if left != null and left.can_merge(stack) else 0
		var state: Dictionary = stack.state.duplicate(true)
		Events.items.picked_up.emit(
			_entity(), ItemStack.create(stack.item_id, before - kept, state)
		)
	return true


## Uses one item. It is kept, with a message, when it would do nothing.
func use(grid: ItemGrid, index: int) -> bool:
	var stack: ItemStack = grid.at(index)
	var def: ItemDef = ItemDef.of(stack)
	if def == null or not def.is_usable():
		return false
	if not ItemEffect.apply_all(def, _entity()):
		_toast(&"items.no_effect", stack)
		return false
	Events.items.used.emit(_entity(), grid.take(index, 1))
	return true


## Uses the strongest healing item that wastes nothing, or else the weakest one.
func use_best_healing() -> bool:
	var health: HealthComponent = HealthComponent.of(self)
	if health == null:
		return false
	var missing: float = health.max_health - health.health
	var best_grid: ItemGrid = null
	var best_index: int = -1
	var best_score: float = -INF
	for grid: ItemGrid in [hotbar, backpack]:
		for index: int in grid.size():
			var def: ItemDef = ItemDef.of(grid.at(index))
			if def == null or not def.has_tag(HEALING_TAG):
				continue
			var amount: float = _healing(def)
			var score: float = amount if amount <= missing else -amount
			if score > best_score:
				best_grid = grid
				best_index = index
				best_score = score
	if best_grid == null:
		Events.ui.toast_requested.emit(&"items.no_healing", {})
		return false
	return use(best_grid, best_index)


## Puts items on the ground at the entity's feet.
func drop(grid: ItemGrid, index: int, count: int = -1) -> bool:
	var entity: Node2D = _entity() as Node2D
	var world: WorldRoot = WorldRoot.current(get_tree())
	var stack: ItemStack = grid.at(index)
	if stack == null or world == null or entity == null:
		return false
	if not ItemDef.of(stack).can_drop():
		_toast(&"items.cannot_drop", stack)
		return false
	var dropped: ItemStack = grid.take(index, count)
	if dropped == null:
		return false
	ItemPickup.spawn(world, dropped, entity.global_position, LevelBody.level_of(self))
	Events.items.dropped.emit(entity, dropped)
	return true


# --- Saving


func save_state() -> Dictionary:
	return {
		"backpack": backpack.save_state(),
		"hotbar": hotbar.save_state(),
		"equipment": equipment.save_state(),
		"selected": selected,
	}


func load_state(state: Dictionary) -> void:
	selected = int(state["selected"] as float)
	backpack.load_state(state["backpack"] as Dictionary)
	hotbar.load_state(state["hotbar"] as Dictionary)
	equipment.load_state(state["equipment"] as Dictionary)


func _receive(stack: ItemStack) -> int:
	var left: int = give(stack)
	if left < stack.count:
		var taken: ItemStack = ItemStack.create(
			stack.item_id, stack.count - left, stack.state.duplicate(true)
		)
		Events.items.picked_up.emit(_entity(), taken)
	return left


func _entity() -> Node:
	return Components.entity_of(self)


func _toast(key: StringName, stack: ItemStack) -> void:
	Events.ui.toast_requested.emit(
		key, {"item": Localization.text(ItemDef.of(stack).name_key), "count": stack.count}
	)


func _healing(def: ItemDef) -> float:
	var total: float = 0.0
	for use_effect: Dictionary in def.use_effects:
		if use_effect["effect"] == "heal":
			total += use_effect["amount"] as float
	return total


func _hotbar_accepts(_index: int, stack: ItemStack) -> bool:
	return ItemDef.of(stack).is_holdable()


func _equipment_accepts(index: int, stack: ItemStack) -> bool:
	return ItemDef.of(stack).equip_slot == EQUIPMENT_SLOTS[index]


func _on_grid_changed() -> void:
	_announce(HAND, held())
	for index: int in EQUIPMENT_SLOTS.size():
		_announce(EQUIPMENT_SLOTS[index], equipment.at(index))
	changed.emit()


func _announce(slot: StringName, stack: ItemStack) -> void:
	if _announced.get(slot) == stack:
		return
	_announced[slot] = stack
	Events.items.equipped.emit(_entity(), slot, stack)
