extends GutTest
## Nothing the people of the valley say is longer than two lines on the screen, and no answer
## longer than one.

const LINES: int = 2


func _is_ours(def: DialogueDef) -> bool:
	return String(def.id).begins_with("dialogue.coldwater.")


func _height(text: String, width: float) -> int:
	var font: Font = ThemeDB.get_project_theme().default_font
	var size: int = Content.tuning(&"ui").integer("subtitles.size.medium")
	var tall: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size).y
	return roundi(tall / font.get_height(size))


func test_no_line_blocks_the_screen() -> void:
	var seen: int = 0
	for each: ContentDef in Content.registry(DialogueDef.KIND).all():
		var def: DialogueDef = each as DialogueDef
		if not _is_ours(def):
			continue
		for node: Dictionary in def.nodes:
			for line: Dictionary in node.get("lines", []):
				_check_line(def, line)
				seen += 1
			for choice: Dictionary in node.get("choices", []):
				var answer: String = Localization.text(StringName(choice["text_key"] as String))
				assert_eq(_height(answer, DialogueScreen.WIDTH), 1, answer)
	assert_gt(seen, 60)


func _check_line(def: DialogueDef, line: Dictionary) -> void:
	var text: String = Localization.text(StringName(line["text_key"] as String))
	if def.mode != DialogueDef.RADIO:
		assert_lte(_height(text, DialogueScreen.WIDTH), LINES, text)
		return
	var speaker: StringName = StringName(line.get("speaker", def.npc) as String)
	var name_key: StringName = (Content.registry(&"npcs").get_def(speaker) as NpcDef).name_key
	var width: float = UiSubtitles.WIDTH - UiSubtitles.PADDING
	assert_lte(_height(Localization.text(name_key) + "   " + text, width), LINES, text)
