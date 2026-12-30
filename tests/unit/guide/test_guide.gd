extends GutTest
## The entries as data, and what the guide remembers.

const LONGEST: int = 260


func _entries() -> Array[GuideEntryDef]:
	var result: Array[GuideEntryDef] = []
	for def: ContentDef in Content.registry(GuideEntryDef.KIND).all():
		result.append(def as GuideEntryDef)
	return result


func test_every_enemy_has_exactly_one_entry_and_a_picture() -> void:
	for def: ContentDef in Content.enemies.all():
		var about: Array[GuideEntryDef] = _entries().filter(
			func(entry: GuideEntryDef) -> bool: return def.id in entry.enemies
		)
		assert_eq(about.size(), 1, "%s has an entry in content/guide" % def.id)
	for entry: GuideEntryDef in _entries():
		if not entry.enemies.is_empty():
			var figure: Node2D = GuidePortrait.figure_of(entry.enemy())
			var is_drawn: bool = figure is ArtRig or figure.get_child_count() > 0
			assert_true(is_drawn, "%s has a picture" % entry.id)
			figure.free()


func test_entries_are_short_and_their_buttons_exist() -> void:
	for entry: GuideEntryDef in _entries():
		for key: StringName in [entry.text_key, entry.tip_key]:
			assert_between(Localization.text(key).length(), 1, LONGEST, key)
		assert_eq(entry.enemies.is_empty(), entry.chapter == GuideEntryDef.BASICS, entry.id)
		for action: StringName in entry.actions:
			assert_true(InputMap.has_action(action), "%s: %s" % [entry.id, action])
			var name_key: StringName = StringName("ui.action." + action)
			assert_ne(Localization.text(name_key), String(name_key))


func test_every_item_has_a_chapter() -> void:
	for def: ContentDef in Content.items.all():
		assert_has(GuidePage.THINGS, GuidePage.chapter_of(def as ItemDef), def.id)


func test_numbers_are_known_after_enough_of_them() -> void:
	var book: GuideLog = autofree(GuideLog.new()) as GuideLog
	var husk: GuideEntryDef = GuideEntryDef.about(&"enemy.husk")
	var brute: GuideEntryDef = GuideEntryDef.about(&"enemy.brute")
	assert_false(book.knows(husk))
	assert_true(book.knows(GuideEntryDef.by_id(&"guide.night")), "the basics are open")
	watch_signals(book)
	book.meet(&"enemy.husk")
	book.meet(&"enemy.husk")
	assert_signal_emit_count(book, "met", 1)
	assert_true(book.knows(husk))
	assert_true(book.has_unread(&"infected"))
	for _each: int in husk.kills_to_study():
		assert_false(book.is_studied(husk))
		book.count_kill(&"enemy.husk")
	assert_true(book.is_studied(husk))
	book.count_kill(&"enemy.brute")
	assert_true(book.is_studied(brute), "a big one teaches at once")


func test_an_entry_about_two_enemies_counts_both() -> void:
	var book: GuideLog = autofree(GuideLog.new()) as GuideLog
	book.count_kill(&"enemy.scavenger")
	book.count_kill(&"enemy.scavenger_gunman")
	assert_eq(book.kills_of(GuideEntryDef.by_id(&"guide.scavenger")), 2)


func test_it_is_saved_and_forgives_what_is_gone() -> void:
	var book: GuideLog = autofree(GuideLog.new()) as GuideLog
	book.count_kill(&"enemy.husk")
	book.meet(&"enemy.lurker")
	book.read(&"guide.husk")
	book.find_item(&"item.bandage")
	var state: Dictionary = JSON.parse_string(JSON.stringify(book.save_state()))
	(state["met"] as Array).append("guide.removed")
	(state["items"] as Array).append("item.removed")
	var other: GuideLog = autofree(GuideLog.new()) as GuideLog
	other.load_state(state)
	assert_eq(other.save_state(), book.save_state())
	assert_false(other.is_unread(&"guide.husk"))
	assert_true(other.is_unread(&"guide.lurker"))
	other.load_state({})
	assert_eq(other.items().size(), 0)


func test_the_speed_is_told_by_what_the_player_can_do() -> void:
	var husk: PackedStringArray = GuidePage.measure_of(GuideEntryDef.by_id(&"guide.husk"))
	assert_has(husk, Localization.text(&"guide.speed.walk"))
	var sprinter: PackedStringArray = GuidePage.measure_of(GuideEntryDef.by_id(&"guide.sprinter"))
	assert_has(sprinter, Localization.text(&"guide.speed.sprint"))
