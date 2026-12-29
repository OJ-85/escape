class_name Factions
extends Node
## What each faction thinks of the player, from -100 to 100, and what follows from it.
## A world system. See docs/features/factions.md.

const GROUP: StringName = &"factions"
const LIMIT: int = 100
## Worst first.
const STANDINGS: Array[StringName] = [&"hostile", &"cold", &"neutral", &"trusted", &"allied"]

var _values: Dictionary[StringName, int] = {}
## When harm to each person last counted, in total in-game minutes, by instance ID.
var _harmed: Dictionary[int, float] = {}
var _tuning: TuningTable = Content.tuning(&"factions")


static func current(tree: SceneTree) -> Factions:
	return tree.get_first_node_in_group(GROUP) as Factions


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Events.combat.entity_damaged.connect(_on_entity_damaged)
	Events.combat.entity_died.connect(_on_entity_died)
	Services.save.register_section(&"factions", save_state, load_state)


func reputation(id: StringName) -> int:
	return _values.get(id, _def(id).start)


## Adds to a reputation. Its rivals take part of a gain badly.
func change(id: StringName, amount: int) -> void:
	var before: StringName = standing(id)
	if not _set_value(id, reputation(id) + amount):
		return
	if standing(id) != before:
		_toast(&"factions.toast.standing", id)
	else:
		_toast(&"factions.toast.better" if amount > 0 else &"factions.toast.worse", id)
	if amount <= 0:
		return
	var rivals: Dictionary = _def(id).rivals
	for rival: String in rivals:
		var share: float = rivals[rival]
		_set_value(StringName(rival), reputation(StringName(rival)) - roundi(amount * share))


## The name of the band that the reputation is in, from STANDINGS.
func standing(id: StringName) -> StringName:
	var value: int = reputation(id)
	var result: StringName = STANDINGS[0]
	for name_of_band: StringName in STANDINGS:
		if value >= _tuning.integer("standing.%s" % name_of_band):
			result = name_of_band
	return result


func is_at_least(id: StringName, wanted: StringName) -> bool:
	return STANDINGS.find(standing(id)) >= STANDINGS.find(wanted)


## Its people attack on sight, and will neither talk nor trade.
func is_hostile(id: StringName) -> bool:
	return standing(id) == STANDINGS[0]


## Factor on what the player pays. Below 1 for friends.
func price_factor(id: StringName) -> float:
	return _tuning.number("price_factor.%s" % standing(id))


## The faction that uses a team name, or empty.
static func of_team(team: StringName) -> StringName:
	for def: ContentDef in Content.registry(&"factions").all():
		if (def as FactionDef).team == team:
			return def.id
	return &""


func save_state() -> Dictionary:
	var state: Dictionary = {}
	for id: StringName in _values:
		state[String(id)] = _values[id]
	return state


func load_state(state: Dictionary) -> void:
	_values.clear()
	for id: String in state:
		if Content.registry(&"factions").has(StringName(id)):
			_values[StringName(id)] = int(state[id] as float)


func _def(id: StringName) -> FactionDef:
	return Content.registry(&"factions").get_def(id) as FactionDef


## Returns whether anything changed.
func _set_value(id: StringName, value: int) -> bool:
	var limited: int = clampi(value, -LIMIT, LIMIT)
	if limited == reputation(id):
		return false
	_values[id] = limited
	Events.progress.reputation_changed.emit(id, limited)
	return true


func _toast(key: StringName, id: StringName) -> void:
	var words: Dictionary = {
		"faction": Localization.text(_def(id).name_key),
		"standing": Localization.text(StringName("factions.standing.%s" % standing(id))),
	}
	Events.ui.toast_requested.emit(key, words)


## A fight counts once, not once per blow.
func _on_entity_damaged(entity: Node, info: DamageInfo) -> void:
	var id: StringName = _harmed_faction(entity, info)
	if id == &"":
		return
	var now: float = GameClock.total_minutes()
	var pause: float = _tuning.number("harm.repeat_after_hours") * 60.0
	var last: float = _harmed.get(entity.get_instance_id(), -INF)
	if now - last >= pause:
		_harmed[entity.get_instance_id()] = now
		change(id, _tuning.integer("harm.attack"))


func _on_entity_died(entity: Node, info: DamageInfo) -> void:
	var id: StringName = _harmed_faction(entity, info)
	# Whoever bleeds to death dies without an attacker.
	if info.source == null and _harmed.has(entity.get_instance_id()):
		id = _faction_of(entity)
	if id != &"":
		change(id, _tuning.integer("harm.kill"))


## The faction of a person whom the player hurt, or empty.
func _harmed_faction(entity: Node, info: DamageInfo) -> StringName:
	if not is_instance_valid(info.source):
		return &""
	return _faction_of(entity) if info.source.is_in_group(Groups.PLAYER) else &""


func _faction_of(entity: Node) -> StringName:
	for node: Node in entity.find_children("*", "Hurtbox", true, false):
		return of_team((node as Hurtbox).team)
	return &""
