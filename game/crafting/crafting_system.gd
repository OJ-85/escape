class_name CraftingSystem
extends Node
## One per world. Knows every workbench, stove and the player's own hands, moves their work
## along with the clock, and remembers which blueprints were read.

const GROUP: StringName = &"crafting_system"
const SECTION: StringName = &"crafting"

var _stations: Dictionary[StringName, CraftingStation] = {}
## Blueprint items that were read. Not their recipes, so that a blueprint can grow later.
var _read: Array[StringName] = []
var _minutes: float = -1.0
var _tuning: TuningTable = Content.tuning(&"crafting")


static func current(tree: SceneTree) -> CraftingSystem:
	return tree.get_first_node_in_group(GROUP) as CraftingSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	station_of(CraftingStation.HAND, CraftingStation.HAND)
	Events.combat.attack_started.connect(_on_attack_started)
	Events.combat.entity_damaged.connect(_on_damaged)
	Services.save.register_section(SECTION, save_state, load_state)


func _process(_delta: float) -> void:
	var now: float = GameClock.total_minutes()
	# The clock also jumps back, when a save is loaded.
	if _minutes >= 0.0 and now > _minutes:
		advance(now - _minutes)
	_minutes = now


# --- Stations


## The player's own hands.
func hands() -> CraftingStation:
	return _stations[CraftingStation.HAND]


## Made on first use.
func station_of(id: StringName, kind: StringName) -> CraftingStation:
	if not _stations.has(id):
		var station: CraftingStation = CraftingStation.new(id, kind)
		station.finished.connect(_on_finished.bind(station))
		_stations[id] = station
	return _stations[id]


func all_stations() -> Array[CraftingStation]:
	return _stations.values()


## The generator that feeds a station, or null.
func power_of(station: CraftingStation) -> HideoutPower:
	var hideouts: HideoutSystem = HideoutSystem.current(get_tree())
	if station.hideout_id == &"" or hideouts == null:
		return null
	return hideouts.state_of(station.hideout_id).power


## What lies in the stash of the hideout that a station stands in, or null.
func stash_of(station: CraftingStation) -> ItemGrid:
	if station.hideout_id == &"":
		return null
	for node: Node in get_tree().get_nodes_in_group(HideoutStash.GROUP):
		if (node as HideoutStash).hideout_id == station.hideout_id:
			return ItemStorage.of(node).grid
	return null


## Moves all work forward, in in-game minutes.
func advance(minutes: float) -> void:
	for station: CraftingStation in _stations.values():
		station.advance(minutes, power_of(station))
	_hand_over()


# --- Recipes


func knows(recipe: RecipeDef) -> bool:
	return recipe.blueprint == &"" or recipe.blueprint in _read


func has_read(blueprint: StringName) -> bool:
	return blueprint in _read


func learn(blueprint: StringName) -> void:
	if not has_read(blueprint):
		_read.append(blueprint)


## What the player can make at a station and knows about, also with a tier it lacks yet.
func recipes_for(station: CraftingStation) -> Array[RecipeDef]:
	var result: Array[RecipeDef] = []
	for def: ContentDef in Content.registry(RecipeDef.KIND).all():
		var recipe: RecipeDef = def as RecipeDef
		if station.offers(recipe) and knows(recipe):
			result.append(recipe)
	result.sort_custom(_comes_before)
	return result


## Why this cannot be started now, as a text key, or empty.
func problem(
	station: CraftingStation, recipe: RecipeDef, inventory: InventoryComponent
) -> StringName:
	if not station.offers(recipe) or not knows(recipe):
		return &"crafting.problem.unknown"
	if recipe.tier > station.tier:
		return &"crafting.problem.tier"
	if not can_pay(recipe.costs(), inventory):
		return &"crafting.problem.materials"
	return &"crafting.problem.queue" if station.is_full() else &""


## Takes the materials and puts the work at the end of the queue.
func start(station: CraftingStation, recipe: RecipeDef, inventory: InventoryComponent) -> bool:
	if problem(station, recipe, inventory) != &"":
		return false
	_pay(recipe.costs(), inventory)
	station.add(recipe)
	return true


## Gives all materials back, also for work that has begun.
func cancel(station: CraftingStation, index: int, inventory: InventoryComponent) -> void:
	var costs: Dictionary[StringName, int] = station.remove(index).costs()
	for id: StringName in costs:
		_give_or_drop(inventory, ItemStack.create(id, costs[id]))


## Adds the next tier to a workbench. Only at home, because the parts stay there.
func upgrade(station: CraftingStation, inventory: InventoryComponent) -> bool:
	var cost: Dictionary[StringName, int] = station.upgrade_cost()
	if station.hideout_id == &"" or cost.is_empty() or not can_pay(cost, inventory):
		return false
	_pay(cost, inventory)
	station.tier += 1
	station.changed.emit()
	return true


## Work by hand first, then by tier.
static func _comes_before(a: RecipeDef, b: RecipeDef) -> bool:
	if a.station != b.station:
		return a.station == CraftingStation.HAND
	return a.tier < b.tier if a.tier != b.tier else String(a.id) < String(b.id)


static func can_pay(costs: Dictionary[StringName, int], inventory: InventoryComponent) -> bool:
	return costs.keys().all(func(id: StringName) -> bool: return inventory.at_hand(id) >= costs[id])


func _pay(costs: Dictionary[StringName, int], inventory: InventoryComponent) -> void:
	for id: StringName in costs:
		inventory.spend(id, costs[id])


# --- Saving


func save_state() -> Dictionary:
	var stations: Dictionary = {}
	for id: StringName in _stations:
		stations[String(id)] = _stations[id].save_state()
	return {
		"stations": stations,
		"read": _read.map(func(id: StringName) -> String: return String(id)),
	}


## Keeps the station objects that exist, because things in the world hold on to them.
func load_state(data: Dictionary) -> void:
	_minutes = -1.0
	_read.assign(data["read"] as Array)
	var stations: Dictionary = data["stations"]
	for id: StringName in _stations:
		if not stations.has(String(id)):
			var fresh: CraftingStation = CraftingStation.new(id, _stations[id].kind)
			fresh.hideout_id = _stations[id].hideout_id
			_stations[id].load_state(fresh.save_state())
	for id: String in stations:
		var state: Dictionary = stations[id]
		station_of(StringName(id), StringName(state["kind"] as String)).load_state(state)


# --- Finished work


func _on_finished(recipe: RecipeDef, station: CraftingStation) -> void:
	var player: Node = _player()
	if player != null:
		var skills: SkillBody = SkillBody.of(player)
		var left_over: int = roundi(skills.effect(&"salvage")) if skills != null else 0
		if left_over > 0:
			station.put_on_tray(ItemStack.create(recipe.main_material(), left_over))
		Events.items.crafted.emit(player, recipe.product())
	Events.ui.toast_requested.emit(
		&"crafting.done", {"item": Localization.text(recipe.item_def().name_key)}
	)


## What was made by hand goes straight into the backpack, or to the ground when it is full.
func _hand_over() -> void:
	if hands().tray.is_empty() or _player() == null:
		return
	var inventory: InventoryComponent = InventoryComponent.of(_player())
	if not hands().collect(inventory):
		for stack: ItemStack in hands().tray:
			_drop(stack)
		hands().tray.clear()


func _give_or_drop(inventory: InventoryComponent, stack: ItemStack) -> void:
	var left: int = inventory.give(stack)
	if left > 0:
		_drop(ItemStack.create(stack.item_id, left, stack.state))


func _drop(stack: ItemStack) -> void:
	var player: Node2D = _player() as Node2D
	var world: WorldRoot = WorldRoot.current(get_tree())
	ItemPickup.spawn(world, stack, player.global_position, LevelBody.level_of(player))


func _player() -> Node:
	return get_tree().get_first_node_in_group(Groups.PLAYER)


# --- Interruptions


func _on_attack_started(attacker: Node, _kind: StringName) -> void:
	_interrupt(attacker)


## Losing blood does not count, or nobody could make a bandage while bleeding.
func _on_damaged(entity: Node, info: DamageInfo) -> void:
	if info.type != CombatDamage.BLEED:
		_interrupt(entity)


## Nobody winds a bandage in the middle of a fight.
func _interrupt(entity: Node) -> void:
	if entity.is_in_group(Groups.PLAYER) and not hands().jobs.is_empty():
		hands().pause_minutes = _tuning.number("hand.interrupt_minutes")
