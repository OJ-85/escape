class_name EncounterRules
extends StoryRule
## The conditions and effects with which conversations steer the encounter they belong to.


func is_met(rule: StringName, args: Dictionary) -> bool:
	if rule == &"encounter_met":
		var director: EncounterDirector = EncounterDirector.current(tree())
		return director != null and is_long_met(director.picker, args)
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


## Whether the player came close to an encounter at least `days` ago.
static func is_long_met(picker: EncounterPicker, args: Dictionary) -> bool:
	var id: StringName = StringName(args["encounter"] as String)
	if not picker.met.has(id):
		return false
	var since: float = GameClock.total_minutes() - picker.last_minute.get(id, 0.0)
	return since >= (args.get("days", 0.0) as float) * GameClock.HOURS * 60.0


static func _stage() -> EncounterStage:
	var director: EncounterDirector = EncounterDirector.current(tree())
	return director.stage if director != null else null
