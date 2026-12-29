extends RefCounted
## Console commands of the combat feature. They act on the player.


func _init() -> void:
	Debug.register(&"hurt", "hurt <amount> [type] [limb]", "Damage the player", _hurt)
	Debug.register(&"wound", "wound <bleeding|fracture|none>", "Wound or treat the player", _wound)
	Debug.register(&"moveset", "moveset <id>", "Change the player's melee moves", _moveset)
	Debug.register(&"refresh", "refresh", "Restore the player's health and stamina", _refresh)


func _player() -> Node:
	return Debug.get_tree().get_first_node_in_group(Groups.PLAYER)


func _hurt(words: PackedStringArray) -> String:
	if words.is_empty() or _player() == null:
		return "Needs an amount and a player"
	var type: StringName = StringName(words[1]) if words.size() > 1 else DamageInfo.BLUNT
	var info: DamageInfo = DamageInfo.create(words[0].to_float(), type)
	if words.size() > 2:
		info.limb = StringName(words[2])
	return "Lost %.1f health" % HealthComponent.of(_player()).apply_damage(info)


func _wound(words: PackedStringArray) -> String:
	if words.is_empty() or _player() == null:
		return "Needs a wound and a player"
	var wounds: CombatWounds = CombatWounds.of(_player())
	if words[0] == "none":
		wounds.treat_all()
		return "Treated"
	if not StringName(words[0]) in CombatWounds.ALL:
		return "No such wound"
	wounds.inflict(StringName(words[0]))
	return "Now %s" % words[0]


func _moveset(words: PackedStringArray) -> String:
	var known: Array = CombatDamage.tuning().table("movesets").keys()
	if words.is_empty() or _player() == null or not words[0] in known:
		return "Movesets: %s" % ", ".join(known)
	MeleeAttacker.of(_player()).moveset = MeleeMoveset.tuned(StringName(words[0]))
	return "Now fighting with %s" % words[0]


func _refresh(_words: PackedStringArray) -> String:
	if _player() == null:
		return "Needs a player"
	var health: HealthComponent = HealthComponent.of(_player())
	health.revive(health.max_health)
	var stamina: MeterComponent = MeterComponent.of(_player(), MeterComponent.STAMINA)
	stamina.value = stamina.maximum
	CombatBody.of(_player()).restore()
	CombatWounds.of(_player()).treat_all()
	return "Restored"
