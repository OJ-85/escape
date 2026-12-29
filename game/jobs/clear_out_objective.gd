class_name ClearOutObjective
extends QuestObjective
## Kill the pack that has moved into a location. The pack comes once the player is there, and
## whoever of it gets lost is replaced, so the job can always be finished.

## Looking for a way in is dear, so it happens only every so many calls.
const CALLS_PER_LOOK: int = 3

var _pack: Array[Infected] = []
var _entry: NightEntry = null
var _calls: int = 0


func begin() -> void:
	Events.combat.entity_died.connect(_on_entity_died)


func end() -> void:
	Events.combat.entity_died.disconnect(_on_entity_died)


func refresh() -> void:
	_calls += 1
	if _calls % CALLS_PER_LOOK != 0:
		return
	_pack.assign(_pack.filter(func(each: Variant) -> bool: return is_instance_valid(each)))
	if _pack.size() < needed - count and _is_player_there():
		_bring_one()


func _is_player_there() -> bool:
	var here: Node2D = player()
	if here == null or LevelBody.level_of(here) == Layers.Level.BELOW:
		return false
	for node: Node in tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if location.location_id == text("location"):
			return location.bounds().has_point(here.global_position)
	return false


func _bring_one() -> void:
	var world: WorldRoot = WorldRoot.current(tree())
	if _entry == null:
		_entry = NightEntry.new(world)
	var at: Vector2 = _entry.find(player().global_position, Rng.stream(&"jobs"))
	if at == NightEntry.NOWHERE:
		return
	var infected: Infected = InfectedSystem.current(tree()).spawn(
		text("enemy"), at, Layers.Level.STREET
	)
	# After loading a save the job brings its own again.
	EncounterStage.forget_in_saves(infected)
	infected.behaviour.investigate(player().global_position)
	_pack.append(infected)


func _on_entity_died(entity: Node, _info: DamageInfo) -> void:
	if entity in _pack:
		_pack.erase(entity)
		add()
