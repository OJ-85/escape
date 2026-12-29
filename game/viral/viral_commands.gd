extends RefCounted
## Console commands of the infection. `viral <0-100>` belongs to the interface feature.


func _init() -> void:
	Debug.register(&"infection", "infection", "Show the state and what it does", _infection)
	Debug.register(&"bite", "bite", "Let something infected bite the player", _bite)
	Debug.register(&"gas", "gas", "Gas at the player", _gas)
	Debug.register(&"vision", "vision <ripple|phantom>", "See what is not there", _vision)
	Debug.register(&"mutate", "mutate [id|none]", "Pick a mutation, or list them", _mutate)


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


func _vision(words: PackedStringArray) -> String:
	var visions: ViralVisions = ViralVisions.current(Debug.get_tree())
	if visions == null or words.is_empty():
		return "Usage: vision <ripple|phantom>, while a run is played"
	if words[0] == "phantom":
		return "Look around" if visions.show_phantom() != null else "No room for one here"
	return "Did you hear that?" if visions.make_ripple() else "No room for one here"


func _mutate(words: PackedStringArray) -> String:
	var known: Array[ContentDef] = Content.registry(ViralMutationDef.KIND).all()
	if words.is_empty() or _player() == null:
		return "\n".join(known.map(func(def: ContentDef) -> String: return String(def.id)))
	var viral: ViralLoad = ViralLoad.of(_player())
	if words[0] == "none":
		viral.mutations.clear()
		return "Back to normal"
	var id: StringName = StringName(words[0])
	if not Content.registry(ViralMutationDef.KIND).has(id):
		return "No such mutation"
	viral.choose(ViralMutationDef.find(id))
	return "Picked"
