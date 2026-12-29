extends GutTest
## Schedules, and what is remembered about people.


func before_each() -> void:
	Services.save.reset()
	add_child_autofree(QuestLog.new())


func _def(schedule: Array) -> NpcDef:
	var def: NpcDef = NpcDef.new()
	def.populate({"id": "npc.test", "schedule": schedule})
	return def


func test_the_schedule_wraps_around_midnight() -> void:
	var def: NpcDef = _def([{"from": 22.0, "place": "bed"}, {"from": 7.0, "place": "shop"}])
	assert_eq(def.entry_at(8.0)["place"], "shop")
	assert_eq(def.entry_at(22.0)["place"], "bed")
	assert_eq(def.entry_at(3.0)["place"], "bed")
	assert_true(_def([]).entry_at(3.0).is_empty())


func test_the_schedule_can_change_with_the_story() -> void:
	var gone: Array = [{"if": "flag", "flag": "test.gone"}]
	var def: NpcDef = _def(
		[{"from": 0.0, "place": "shop"}, {"from": 0.1, "away": true, "when": gone}]
	)
	assert_eq(def.entry_at(12.0).get("place"), "shop")
	QuestLog.current(get_tree()).set_flag(&"test.gone")
	assert_true(def.entry_at(12.0).get("away", false) as bool)


func test_longer_lines_stay_longer() -> void:
	var short: float = NpcRadio.reading_seconds(&"npc.samples.abel.bark_1")
	assert_gt(NpcRadio.reading_seconds(&"npc.samples.broadcast_1"), short)
