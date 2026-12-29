extends RefCounted
## Console commands of the infection. `viral <0-100>` belongs to the interface feature.


func _init() -> void:
	Debug.register(&"infection", "infection", "Show the state and what it does", _infection)
	Debug.register(&"bite", "bite", "Let something infected bite the player", _bite)
	Debug.register(&"gas", "gas", "Gas at the player", _gas)


func _player() -> Node2D:
	return Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func _infection(_words: PackedStringArray) -> String:
	var viral: ViralLoad = ViralLoad.of(_player()) if _player() != null else null
	if viral == null:
		return "Needs a player"
	var lines: PackedStringArray = ["%s at %.1f" % [viral.state, viral.amount()]]
	for each: StringName in ViralLoad.EFFECTS:
		lines.append("%s: %.2f" % [each, viral.effect(each)])
	return "\n".join(lines)


func _bite(_words: PackedStringArray) -> String:
	if _player() == null:
		return "Needs a player"
	var info: DamageInfo = DamageInfo.create(5.0, DamageInfo.BITE, null, ViralBites.INFECTED_TEAM)
	HealthComponent.of(_player()).apply_damage(info)
	return "Viral Load is %.1f" % ViralLoad.of(_player()).amount()


func _gas(_words: PackedStringArray) -> String:
	if _player() == null:
		return "Needs a player"
	GasCloud.release(Debug.get_tree(), _player().global_position, LevelBody.level_of(_player()))
	return "Do not breathe"
