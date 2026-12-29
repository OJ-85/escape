extends RefCounted
## Console command of the infected.


func _init() -> void:
	Debug.register(
		&"infected",
		"infected [spawn <type> [count] | wake | kill]",
		"Count, spawn, wake or kill infected",
		_run
	)


func _run(words: PackedStringArray) -> String:
	var system: InfectedSystem = InfectedSystem.current(Debug.get_tree())
	if system == null:
		return "No world is open"
	var all: Array[Node] = Debug.get_tree().get_nodes_in_group(Groups.INFECTED)
	match words[0] if not words.is_empty() else "":
		"":
			return _count(all)
		"spawn" when words.size() > 1:
			return _spawn(system, words)
		"wake":
			for node: Node in all:
				if node is Infected and (node as Infected).state == Infected.State.DORMANT:
					(node as Infected).set_state(Infected.State.IDLE)
			return "Woke them all"
		"kill":
			for node: Node in all:
				var health: HealthComponent = HealthComponent.of(node)
				health.apply_damage(DamageInfo.create(health.health, DamageInfo.BLUNT))
			return "Killed %d" % all.size()
	return "Usage: infected [spawn <type> [count] | wake | kill]"


## In a ring around the player, far enough away to react to.
func _spawn(system: InfectedSystem, words: PackedStringArray) -> String:
	var id: StringName = StringName("enemy." + words[1])
	if not Content.enemies.has(id):
		return "Unknown type: %s" % words[1]
	var count: int = clampi(words[2].to_int(), 1, 500) if words.size() > 2 else 1
	var player: Node2D = Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var centre: Vector2 = player.global_position if player != null else Vector2.ZERO
	var level: Layers.Level = LevelBody.level_of(player) if player != null else Layers.Level.STREET
	for index: int in count:
		var ring: float = Units.m(6.0 + floorf(index / 16.0))
		system.spawn(id, centre + Vector2.from_angle(index * TAU / 16.0) * ring, level)
	return "Spawned %d %s" % [count, words[1]]


func _count(all: Array[Node]) -> String:
	var states: Dictionary[String, int] = {}
	for node: Node in all:
		if node is Infected:
			var state: String = String(Infected.State.find_key((node as Infected).state))
			states[state.to_lower()] = states.get(state.to_lower(), 0) + 1
	return "%d infected %s" % [all.size(), states]
