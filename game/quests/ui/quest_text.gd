class_name QuestText
extends RefCounted
## Lines about a quest, for the journal and the display.

const DONE: String = "✓"
const OPEN: String = "–"


## The objectives of the current stage, each {"text", "done", "optional"}.
static func objectives(progress: QuestProgress) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data: Dictionary in progress.def.objectives(progress.stage):
		var id: StringName = StringName(data["id"] as String)
		var is_done: bool = progress.is_objective_done(id)
		var line: String = Localization.text(StringName(data["text_key"] as String))
		var needed: int = QuestDef.needed(data)
		if needed > 1 and not is_done:
			line += "  %d/%d" % [progress.counts.get(id, 0), needed]
		if data.get("optional", false):
			line = Localization.text(&"quests.optional", {"objective": line})
		result.append({"text": line, "done": is_done})
	return result


static func objective_label(line: Dictionary) -> Label:
	var is_done: bool = line["done"]
	var label: Label = UiKit.plain_label("%s  %s" % [DONE if is_done else OPEN, line["text"]])
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_done:
		label.modulate.a = 0.55
	return label
