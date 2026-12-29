extends RefCounted
## Console command of the humans.


func _init() -> void:
	Debug.register(
		&"human", "human [spawn <type> [count] | kill]", "Count, spawn or kill humans", _run
	)


func _run(words: PackedStringArray) -> String:
	var system: HumanSystem = HumanSystem.current(Debug.get_tree())
	if system == null:
		return "No world is open"
	match words[0] if not words.is_empty() else "":
		"":
			return _count(system)
		"spawn" when words.size() > 1:
			return _spawn(system, words)
		"kill":
			var all: Array[HumanUnit] = system.units().duplicate()
			for unit: HumanUnit in all:
				unit.health.apply_damage(DamageInfo.create(unit.health.health * 10.0, &"fall"))
			return "Killed %d" % all.size()
	return "Usage: human [spawn <type> [count] | kill]"


## Side by side, a good way off to the right of the player.
func _spawn(system: HumanSystem, words: PackedStringArray) -> String:
	var id: StringName = StringName("enemy." + words[1])
	if not Content.enemies.has(id) or not Content.enemies.get_def(id).has_tag(&"human"):
		return "Unknown type: %s" % words[1]
	var count: int = clampi(words[2].to_int(), 1, 50) if words.size() > 2 else 1
	var player: Node2D = Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var at: Vector2 = player.global_position if player != null else Vector2.ZERO
	var level: Layers.Level = LevelBody.level_of(player) if player != null else Layers.Level.STREET
	for index: int in count:
		var place: Vector2 = Vector2(8.0, (index - (count - 1) / 2.0) * 1.5)
		system.spawn(id, at + place * Units.PER_METRE, level)
	return "Spawned %d %s" % [count, words[1]]


func _count(system: HumanSystem) -> String:
	var lines: PackedStringArray = []
	for unit: HumanUnit in system.units():
		var state: String = ""
		if unit is Human:
			state = String(Human.State.find_key((unit as Human).state)).to_lower()
		lines.append("%s %s, %d health" % [unit.def_id, state, unit.health.health])
	return "%d humans\n%s" % [lines.size(), "\n".join(lines)]
