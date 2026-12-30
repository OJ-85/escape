class_name GuideLog
extends Node
## What the player has met, brought down and carried in this run. The field guide shows it.
## A play system, so sandboxes stay quiet. See docs/features/guide.md.

## An enemy was met for the first time.
signal met(entry: GuideEntryDef)

const GROUP: StringName = &"guide_log"
const SECTION: StringName = &"guide"

var _met: Array[StringName] = []
var _unread: Array[StringName] = []
var _kills: Dictionary[StringName, int] = {}
var _items: Dictionary[StringName, bool] = {}
var _entry_of: Dictionary[StringName, GuideEntryDef] = {}
var _inventory: InventoryComponent = null
var _since_look: float = 0.0
var _tuning: TuningTable = Content.tuning(&"guide")


static func current(tree: SceneTree) -> GuideLog:
	return tree.get_first_node_in_group(GROUP) as GuideLog


func _init() -> void:
	for def: ContentDef in Content.registry(GuideEntryDef.KIND).all():
		var entry: GuideEntryDef = def as GuideEntryDef
		for enemy_id: StringName in entry.enemies:
			_entry_of[enemy_id] = entry


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.combat.entity_died.connect(_on_died)
	Events.combat.entity_damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	_since_look += delta
	if _since_look < _tuning.number("look_seconds"):
		return
	_since_look = 0.0
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return
	_follow(InventoryComponent.of(player))
	_look_around(player)


## Entries about basics are known to everybody.
func knows(entry: GuideEntryDef) -> bool:
	return entry.enemies.is_empty() or entry.id in _met


func is_unread(entry_id: StringName) -> bool:
	return entry_id in _unread


func has_unread(chapter: StringName) -> bool:
	return _unread.any(
		func(id: StringName) -> bool: return GuideEntryDef.by_id(id).chapter == chapter
	)


func read(entry_id: StringName) -> void:
	_unread.erase(entry_id)


## How many of the enemies of an entry the player has brought down.
func kills_of(entry: GuideEntryDef) -> int:
	var sum: int = 0
	for enemy_id: StringName in entry.enemies:
		sum += _kills.get(enemy_id, 0)
	return sum


func is_studied(entry: GuideEntryDef) -> bool:
	return kills_of(entry) >= entry.kills_to_study()


## Every item that was carried once, by its ID.
func items() -> Array[StringName]:
	return _items.keys()


func meet(enemy_id: StringName) -> void:
	var entry: GuideEntryDef = _entry_of.get(enemy_id)
	if entry == null or entry.id in _met:
		return
	_met.append(entry.id)
	_unread.append(entry.id)
	var values: Dictionary = {"name": Localization.text(entry.title_key)}
	Events.ui.toast_requested.emit(&"guide.toast", values)
	met.emit(entry)


func count_kill(enemy_id: StringName) -> void:
	meet(enemy_id)
	_kills[enemy_id] = _kills.get(enemy_id, 0) + 1


func find_item(item_id: StringName) -> void:
	_items[item_id] = true


func save_state() -> Dictionary:
	var kills: Dictionary = {}
	for id: StringName in _kills:
		kills[String(id)] = _kills[id]
	return {
		"met": _texts(_met), "unread": _texts(_unread), "kills": kills, "items": _texts(items())
	}


## What a later version of the game no longer has is left out.
func load_state(state: Dictionary) -> void:
	_met.assign(_known(state.get("met", []) as Array, Content.registry(GuideEntryDef.KIND)))
	_unread.assign(_known(state.get("unread", []) as Array, Content.registry(GuideEntryDef.KIND)))
	_kills.clear()
	var kills: Dictionary = state.get("kills", {})
	for id: String in kills:
		_kills[StringName(id)] = int(kills[id] as float)
	_items.clear()
	for id: StringName in _known(state.get("items", []) as Array, Content.items):
		_items[id] = true


func _known(ids: Array, registry: ContentRegistry) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: String in ids:
		if registry.has(StringName(id)):
			result.append(StringName(id))
	return result


func _texts(ids: Array[StringName]) -> Array:
	return ids.map(func(id: StringName) -> String: return String(id))


## Things change hands while the game is paused, so the inventory itself has to say so.
func _follow(inventory: InventoryComponent) -> void:
	if inventory == _inventory or inventory == null:
		return
	_inventory = inventory
	inventory.changed.connect(_note_items)
	_note_items()


func _note_items() -> void:
	if not is_instance_valid(_inventory):
		return
	for grid: ItemGrid in _inventory.grids():
		for index: int in grid.size():
			var stack: ItemStack = grid.at(index)
			if stack != null:
				find_item(stack.item_id)


## One that lies in wait is not met until it moves, or the guide would give it away.
func _look_around(player: Node2D) -> void:
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses == null:
		return
	var reach: float = Units.m(_tuning.number("meet_m"))
	for group: StringName in [Groups.INFECTED, Groups.HUMAN]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			var enemy_id: StringName = _enemy_id(body)
			var entry: GuideEntryDef = _entry_of.get(enemy_id)
			if entry == null or entry.id in _met or _is_hiding(body):
				continue
			if body.global_position.distance_to(player.global_position) > reach:
				continue
			if senses.player_sees(body):
				meet(enemy_id)


func _is_hiding(body: Node2D) -> bool:
	var infected: Infected = body as Infected
	if infected == null or infected.state != Infected.State.DORMANT:
		return false
	return infected.behaviour is InfectedAmbusher


static func _enemy_id(entity: Node) -> StringName:
	if entity is Infected:
		var infected: Infected = entity as Infected
		return infected.def.id if infected.def != null else &""
	if entity is HumanUnit:
		var unit: HumanUnit = entity as HumanUnit
		return unit.def.id if unit.def != null else &""
	return &""


func _on_died(entity: Node, info: DamageInfo) -> void:
	var enemy_id: StringName = _enemy_id(entity)
	if enemy_id != &"" and SkillSources.is_by_player(info):
		count_kill(enemy_id)


## Whoever hurts the player has been met, seen or not.
func _on_damaged(entity: Node, info: DamageInfo) -> void:
	if entity.is_in_group(Groups.PLAYER) and is_instance_valid(info.source):
		meet(_enemy_id(info.source))
