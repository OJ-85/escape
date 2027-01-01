extends ScenarioTest


func test_chosen_stamp_survives_when_its_effect_sleeps() -> void:
	await open_sandbox("viral")
	var viral := ViralLoad.of(sandbox.player)
	var meter := MeterComponent.of(sandbox.player, MeterComponent.VIRAL_LOAD)
	meter.value = 30
	viral.refresh()
	var choice := ViralChoiceScreen.create(viral)
	sandbox.add_child(choice)
	var hands := choice.content.find_children("*", "TextureRect", true, false)
	assert_eq(hands.size(), 3)
	var picture: Texture2D = (hands[0] as TextureRect).texture
	var card := choice.content.find_children("*", "Button", true, false)[0] as Button
	card.pressed.emit()
	assert_true(choice.has_chosen)
	for value: float in [30., 0.]:
		meter.value = value
		viral.refresh()
		var notes := ViralNotes.new()
		sandbox.add_child(notes)
		var worn := notes.find_children("*", "TextureRect", true, false)
		assert_eq(worn.size(), 1)
		var stamp := worn[0] as TextureRect
		assert_same(stamp.texture, picture)
		assert_eq(stamp.modulate.a == 1, value > 0)
		notes.queue_free()
