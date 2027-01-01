extends GutTest


func test_every_faction_has_its_own_badge() -> void:
	var badges: Dictionary = {}
	for faction: ContentDef in Content.registry(&"factions").all():
		var id := StringName(String(faction.id).replace("faction.", "icon.factions."))
		assert_true(Assets.has(id))
		var picture := Assets.texture(id)
		assert_eq(picture.get_size(), Vector2(128, 128))
		assert_false(badges.has(picture))
		badges[picture] = true
