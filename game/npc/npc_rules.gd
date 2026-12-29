extends StoryRule
## The condition `npc_alive` and the effect `radio`.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var people: NpcSystem = NpcSystem.current(tree())
	return people == null or people.is_alive(id_in(args, "npc"))


func apply(_rule: StringName, args: Dictionary) -> void:
	var radio: NpcRadio = NpcRadio.current(tree())
	if radio != null:
		radio.send(id_in(args, "dialogue"))
