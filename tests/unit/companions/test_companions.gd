extends GutTest
## The people themselves: what they say fits the screen, the epilogue knows each of them, and
## what is remembered of them survives a save.

const LINES: int = 2


func _height(text: String, width: float) -> int:
	var font: Font = ThemeDB.get_project_theme().default_font
	var size: int = Content.tuning(&"ui").integer("subtitles.size.medium")
	var tall: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size).y
	return roundi(tall / font.get_height(size))


func _text(data: Dictionary) -> String:
	return Localization.text(StringName(data["text_key"] as String))


func test_no_line_blocks_the_screen() -> void:
	var seen: int = 0
	for each: ContentDef in Content.registry(DialogueDef.KIND).all():
		var def: DialogueDef = each as DialogueDef
		if not String(def.id).begins_with("dialogue.companions."):
			continue
		var name_text: String = Localization.text(
			(Content.registry(&"npcs").get_def(def.npc) as NpcDef).name_key
		)
		for node: Dictionary in def.nodes:
			for line: Dictionary in node.get("lines", []):
				var text: String = _text(line)
				var width: float = DialogueScreen.WIDTH
				if def.mode == DialogueDef.RADIO:
					text = name_text + "   " + text
					width = UiSubtitles.WIDTH - UiSubtitles.PADDING
				assert_lte(_height(text, width), LINES, text)
				seen += 1
			for choice: Dictionary in node.get("choices", []):
				assert_eq(_height(_text(choice), DialogueScreen.WIDTH), 1, _text(choice))
	assert_gt(seen, 40)


func test_everybody_has_a_quest_a_conversation_and_three_epilogues() -> void:
	var slides: Dictionary[StringName, EndingSlide] = {}
	for ending: EndingDef in EndingDef.epilogues():
		for slide: EndingSlide in ending.pages:
			slides[slide.text_key] = slide
	for def: CompanionDef in CompanionDef.all():
		var who: String = String(def.npc).get_slice(".", 2)
		assert_true(Content.quests.has(StringName("quest.companions." + who)), who)
		assert_true(Content.quests.has(StringName("quest.companions.air_" + who)), who)
		for fate: String in ["saved", "left", "dead"]:
			assert_true(slides.has(StringName("companions.%s.%s" % [who, fate])), who + " " + fate)


func test_a_state_is_the_same_after_a_save() -> void:
	var def: CompanionDef = CompanionDef.all()[0]
	var state: CompanionState = CompanionState.new(def)
	state.order = CompanionState.HIDE
	state.role = &"watch"
	state.health = 12.5
	state.region = &"region.millrace"
	state.position = Vector2(120.5, -40.0)
	state.level = Layers.Level.ROOF
	state.is_mustered = true
	state.down_left = 7.0
	var again: CompanionState = CompanionState.new(def)
	var text: String = JSON.stringify(state.save_state())
	again.load_state(JSON.parse_string(text) as Dictionary)
	assert_eq(JSON.stringify(again.save_state()), text)
	assert_true(again.is_with_us())
	assert_true(again.is_down())


func test_the_trail_keeps_the_moves_that_walking_cannot_replace() -> void:
	var trail: CompanionTrail = CompanionTrail.new()
	var player: Node2D = Node2D.new()
	add_child_autofree(player)
	trail.record(player)
	var epoch: int = trail.epoch
	for step: int in 20:
		player.position.x += Units.m(0.5)
		trail.record(player)
	assert_eq(trail.end(), 0, "steps are no moves")
	assert_almost_eq(trail.footprints.size(), 10, 1)
	player.position.x += Units.m(30.0)
	trail.record(player)
	assert_eq(trail.epoch, epoch + 1, "taken somewhere else")
	assert_eq(trail.footprints.size(), 1)
