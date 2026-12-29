extends StoryRule
## The conditions and effects with which conversations steer the encounter they belong to.


func is_met(rule: StringName, args: Dictionary) -> bool:
	var stage: EncounterStage = _stage()
	if stage == null:
		return false
	match rule:
		&"encounter":
			return stage.def.id == id_in(args, "encounter") and not stage.is_settled
		&"encounter_clear":
			return stage.is_clear()
		&"encounter_roll":
			return is_between(stage.roll, args)
	push_error("Unknown condition %s" % rule)
	return false


func apply(rule: StringName, args: Dictionary) -> void:
	var stage: EncounterStage = _stage()
	if stage == null:
		return
	match rule:
		&"encounter_release":
			stage.release(args["group"] as String)
		&"encounter_turn":
			stage.turn_people()
		&"encounter_noise":
			stage.make_noise(id_in(args, "noise"))
		&"encounter_end":
			stage.settle()
		_:
			push_error("Unknown effect %s" % rule)


static func _stage() -> EncounterStage:
	var director: EncounterDirector = EncounterDirector.current(tree())
	return director.stage if director != null else null
