extends GutTest


func after_each() -> void:
	Settings.reset_to_default(UiMotion.REDUCE)


func _person(id: StringName) -> NpcDef:
	return Content.registry(&"npcs").get_def(id) as NpcDef


func test_all_authored_expressions_have_a_speaking_line_and_a_blink() -> void:
	var seen: Dictionary = {}
	for talk: DialogueDef in Content.registry(DialogueDef.KIND).all():
		for part: Dictionary in talk.nodes:
			for line: Dictionary in part.get("lines", []):
				if line.get("narration", false):
					continue
				var who := StringName(line.get("speaker", talk.npc) as String)
				if who == &"" or not Content.registry(&"npcs").has(who):
					continue
				var id := DialogueScreen.picture(_person(who), talk, line["text_key"] as String)
				seen[id] = true
	for key: String in DialogueScreen.Portrait.FRAMES:
		var id := StringName("sprite.portraits." + key)
		assert_true(Assets.has(id), key)
		assert_true(seen.has(id), key)
		var frames: Array = DialogueScreen.Portrait.FRAMES[key]
		var bounds := frames[0] as Rect2
		for lid: Rect2 in [frames[1], frames[2]]:
			assert_true(bounds.encloses(lid), key)


func test_only_a_meeting_can_show_wrens_face() -> void:
	var first := DialogueDef.find(&"dialogue.act1.wren_first")
	var wren := _person(&"npc.act1.wren")
	var receiver := &"sprite.portraits.radio"
	assert_eq(DialogueScreen.picture(wren, first, ""), receiver)
	var visitor := NpcDef.new()
	visitor.id = &"npc.main.wren"
	visitor.portrait = &"sprite.portraits.act1_dunn"
	assert_eq(DialogueScreen.picture(visitor, first, ""), receiver)
	var meeting := DialogueDef.find(&"dialogue.main.wren_face")
	assert_eq(DialogueScreen.picture(visitor, meeting, ""), visitor.portrait)
	var transmission := DialogueDef.new()
	transmission.mode = DialogueDef.RADIO
	transmission.npc = visitor.id
	assert_eq(DialogueScreen.picture(visitor, transmission, ""), receiver)
	assert_eq(
		DialogueScreen.picture(_person(&"npc.side.voice"), first, ""), &"sprite.portraits.stranger"
	)


func test_reduced_motion_does_not_leave_the_eyes_closed() -> void:
	var face := DialogueScreen.Portrait.new()
	add_child_autofree(face)
	face.pose(&"sprite.portraits.act1_dunn")
	face._time = 4.55
	Settings.set_value(UiMotion.REDUCE, true)
	face._process(.01)
	assert_eq(face._time, 0.)
