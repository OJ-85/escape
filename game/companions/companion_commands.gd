extends RefCounted
## Console commands of the companions feature.


func _init() -> void:
	Debug.register(
		&"companion",
		"companion [<npc> join|follow|wait|hide|home|down|up|die|here]",
		"List the companions, or change one",
		_companion
	)


func _companion(words: PackedStringArray) -> String:
	var system: CompanionSystem = CompanionSystem.current(Debug.get_tree())
	if system == null:
		return "There is no world"
	if words.size() < 2:
		return "\n".join(system.everybody().map(_describe))
	var npc_id: StringName = StringName("npc." + words[0].trim_prefix("npc."))
	var state: CompanionState = system.state_of(npc_id)
	if state == null:
		return "%s is no companion" % npc_id
	var body: Npc = system.find(npc_id)
	match words[1]:
		"join":
			system.join(npc_id)
		"here":
			var player: Node2D = system.player_body()
			var level: Layers.Level = LevelBody.level_of(player)
			var at: Vector2 = CompanionSpots.beside(player, player.global_position, level, 1.5)
			system.join(npc_id)
			system.put(state, at, level)
			system.update()
		"down", "die":
			if body != null:
				var hit: DamageInfo = DamageInfo.create(9999.0, DamageInfo.BLUNT)
				HealthComponent.of(body).apply_damage(hit)
				if words[1] == "die":
					# After they have gone down, which happens at the end of the frame.
					state.set_deferred(&"down_left", 0.01)
		"up":
			if body != null:
				CompanionBrain.of(body).get_up()
		_:
			if not system.give_order(npc_id, StringName(words[1])):
				return "%s cannot do that" % npc_id
	return _describe(state)


func _describe(state: CompanionState) -> String:
	var what: String = "dead" if state.is_dead else String(state.order)
	return "%s: %s, %s, %s" % [state.def.npc, what, state.role, state.region]
