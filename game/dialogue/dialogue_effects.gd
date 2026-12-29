extends StoryRule
## The effect `talk`: opens a conversation, after the current one if there is one.


func apply(_rule: StringName, args: Dictionary) -> void:
	var stage: DialogueStage = DialogueStage.current(tree())
	if stage != null:
		stage.open(id_in(args, "dialogue"))
