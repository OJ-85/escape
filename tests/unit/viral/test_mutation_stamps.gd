extends GutTest


func test_each_change_has_a_different_hand() -> void:
	var hands: Dictionary = {}
	for state: StringName in ViralLoad.STATES:
		for mutation: ViralMutationDef in ViralMutationDef.offered_by(state):
			var id := StringName(String(mutation.id).replace("mutation.", "icon.mutations."))
			assert_true(Assets.has(id))
			var picture := ViralChoiceScreen.stamp(mutation.id, 64)
			add_child_autofree(picture)
			assert_same(picture.texture, Assets.texture(id))
			assert_false(hands.has(picture.texture))
			hands[picture.texture] = true
			assert_eq(picture.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(hands.size(), 9)
