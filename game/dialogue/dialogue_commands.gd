extends RefCounted
## Console commands of the dialogue feature.


func _init() -> void:
	Debug.register(&"talk", "talk [dialogue]", "Open a conversation, or list them all", _talk)


func _talk(words: PackedStringArray) -> String:
	if words.is_empty():
		return "\n".join(Content.registry(DialogueDef.KIND).ids())
	var stage: DialogueStage = DialogueStage.current(Debug.get_tree())
	var id: StringName = StringName("dialogue." + words[0].trim_prefix("dialogue."))
	if stage == null or not Content.registry(DialogueDef.KIND).has(id):
		return "There is no %s, or no world" % id
	stage.open(id)
	return "Opened %s" % id
