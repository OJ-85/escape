extends RefCounted
## Console commands of the progression feature.


func _init() -> void:
	Debug.register(&"skills", "skills", "Show experience, levels and perks", _skills)
	Debug.register(&"skill", "skill <tree> <level>", "Raise a tree to a level", _skill)
	Debug.register(&"perk", "perk <perk>", "Take a perk, and the levels it needs", _perk)
	Debug.register(&"mode", "mode [mode]", "Show or change the difficulty", _mode)
	Debug.register(&"die", "die", "Kill the player", _die)
	Debug.register(&"wake", "wake", "Wake up at dawn after a death", _wake)


func _system() -> ProgressionSystem:
	return ProgressionSystem.current(Debug.get_tree())


func _skills(_words: PackedStringArray) -> String:
	if _system() == null:
		return "There is no world"
	var lines: PackedStringArray = []
	for tree: StringName in ProgressionSystem.TREES:
		var values: Array = [tree, _system().level_of(tree), _system().experience_in(tree)]
		lines.append("%s: level %d, %.0f experience" % values)
	for perk: PerkDef in _system().perks():
		lines.append(String(perk.id))
	return "\n".join(lines)


func _skill(words: PackedStringArray) -> String:
	if _system() == null or words.size() < 2 or not StringName(words[0]) in ProgressionSystem.TREES:
		return "Usage: skill <agility|force|wits> <level>, in a world"
	_raise(StringName(words[0]), words[1].to_int())
	return _skills([])


func _perk(words: PackedStringArray) -> String:
	if _system() == null or words.is_empty():
		return "\n".join(Content.registry(PerkDef.KIND).ids())
	var id: StringName = StringName("perk." + words[0].trim_prefix("perk."))
	if not Content.registry(PerkDef.KIND).has(id):
		return "There is no %s" % id
	_raise(PerkDef.by_id(id).tree, PerkDef.by_id(id).level)
	return "Taken" if _system().take_perk(id) else "Its level has been used already"


func _raise(tree: StringName, level: int) -> void:
	var needed: float = 0.0
	for cost: float in ProgressionSystem.level_costs().slice(0, level):
		needed += cost
	_system().add_experience(tree, needed - _system().experience_in(tree))


func _mode(words: PackedStringArray) -> String:
	var mode: RunMode = RunMode.current()
	if not words.is_empty():
		if not StringName(words[0]) in RunMode.MODES:
			return "Modes are " + ", ".join(RunMode.MODES)
		mode.set_mode(StringName(words[0]), mode.has_open_clock)
	return "%s, open clock %s" % [mode.id, mode.has_open_clock]


func _die(_words: PackedStringArray) -> String:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	if player == null:
		return "There is no player"
	HealthComponent.of(player).health = 1.0
	HealthComponent.of(player).apply_damage(DamageInfo.create(1000.0, DamageInfo.FALL))
	return "Dead"


func _wake(_words: PackedStringArray) -> String:
	var system: DeathSystem = DeathSystem.current(Debug.get_tree())
	if system == null or not system.is_player_dead():
		return "Nobody is dead"
	system.wake()
	return "Good morning"
