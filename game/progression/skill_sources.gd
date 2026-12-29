class_name SkillSources
extends Node
## Turns what the player does into experience for Force and Wits. Agility comes from the
## traversal feature, and stealth announces its own.

const BLUEPRINT: StringName = &"blueprint"

## Things the player has made before, by item. Making something for the first time teaches more.
var made: Array[StringName] = []

## Containers that were searched before, by save ID. Opening one again teaches nothing.
var _searched: Dictionary[StringName, bool] = {}


func _ready() -> void:
	Events.combat.entity_damaged.connect(_on_damaged)
	Events.combat.entity_died.connect(_on_died)
	Events.items.crafted.connect(_on_crafted)
	Events.items.used.connect(_on_used)
	Events.items.container_opened.connect(_on_container_opened)


## Whether a hit is the player's work, thrown things included.
static func is_by_player(info: DamageInfo) -> bool:
	if info == null:
		return false
	return _is_player(info.source) or _is_player(info.meta.get(&"thrower"))


## Those who fight back. Harming anybody else teaches nothing.
static func is_foe(entity: Node) -> bool:
	return entity is Infected or entity is HumanUnit


func save_state() -> Array:
	return _searched.keys().map(func(id: StringName) -> String: return String(id))


func load_state(searched: Array) -> void:
	_searched.clear()
	for id: String in searched:
		_searched[StringName(id)] = true


static func _is_player(who: Variant) -> bool:
	return is_instance_valid(who) and (who as Node).is_in_group(Groups.PLAYER)


func _give(tree: StringName, amount: float) -> void:
	if amount > 0.0:
		Events.progress.experience_gained.emit(tree, amount)


func _number(key: String) -> float:
	return ProgressionSystem.tuning().number("experience." + key)


func _on_damaged(entity: Node, info: DamageInfo) -> void:
	if is_foe(entity) and is_by_player(info):
		_give(ProgressionSystem.FORCE, info.amount * _number("force.per_damage"))


func _on_died(entity: Node, info: DamageInfo) -> void:
	if is_foe(entity) and is_by_player(info):
		var health: float = HealthComponent.of(entity).max_health
		_give(ProgressionSystem.FORCE, health * _number("force.per_enemy_health"))


## By what the thing is worth, so that the cheapest one is not the best teacher. Without the
## bonus of the night, which is for those who go out.
func _on_crafted(entity: Node, stack: ItemStack) -> void:
	if not entity.is_in_group(Groups.PLAYER):
		return
	var worth: float = ItemDef.of(stack).value * stack.count
	var amount: float = clampf(
		worth * _number("wits.craft_per_value"),
		_number("wits.craft_least"),
		_number("wits.craft_most")
	)
	if not stack.item_id in made:
		made.append(stack.item_id)
		amount += _number("wits.craft_first")
	(get_parent() as ProgressionSystem).add_experience(ProgressionSystem.WITS, amount)


func _on_used(entity: Node, stack: ItemStack) -> void:
	if entity.is_in_group(Groups.PLAYER) and ItemDef.of(stack).has_tag(BLUEPRINT):
		_give(ProgressionSystem.WITS, _number("wits.blueprint"))


func _on_container_opened(entity: Node, container: Node) -> void:
	var loot: LootContainer = container as LootContainer
	if loot == null or not entity.is_in_group(Groups.PLAYER) or _searched.has(loot.marker.save_id):
		return
	_searched[loot.marker.save_id] = true
	_give(ProgressionSystem.WITS, _number("wits.search"))
