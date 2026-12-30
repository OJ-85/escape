extends GutTest
## What the achievements ask for, and the record of them.

const FOLDER: String = "user://test_achievements"


func before_each() -> void:
	_clear()
	DirAccess.make_dir_recursive_absolute(FOLDER)


func after_each() -> void:
	_clear()


func _clear() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
		DirAccess.remove_absolute(FOLDER)


func _def(data: Dictionary) -> AchievementDef:
	var def: AchievementDef = AchievementDef.new()
	def.populate(data)
	return def


func test_there_are_forty() -> void:
	assert_eq(AchievementDef.all().size(), 40)


func test_every_condition_can_be_asked() -> void:
	for def: AchievementDef in AchievementDef.all():
		# An unknown condition raises an error, which fails the test.
		StoryRules.all_met(def.when)
		assert_true(def.on != &"" or not def.when.is_empty(), "%s can be earned" % def.id)


func test_only_what_it_names_counts() -> void:
	var def: AchievementDef = _def({"on": "quest", "only": ["quest.side.*", "quest.main.toll"]})
	assert_true(def.wants(&"quest", &"quest.side.lot_88"))
	assert_true(def.wants(&"quest", &"quest.main.toll"))
	assert_false(def.wants(&"quest", &"quest.main.fuel"))
	assert_false(def.wants(&"ending", &"quest.side.lot_88"))
	assert_true(_def({"on": "den"}).wants(&"den", &"den.millrace.school"))


func test_a_count_of_the_same_thing_cannot_catch_up() -> void:
	assert_false(_def({"on": "kill", "count": 100}).can_catch_up())
	assert_true(_def({"on": "den", "count": 15, "distinct": true}).can_catch_up())
	assert_true(_def({"on": "den"}).can_catch_up())
	assert_false(_def({"on": "ending", "when": [{"if": "day", "min": 2}]}).can_catch_up())


func test_the_record_survives_a_restart() -> void:
	var record: AchievementRecord = AchievementRecord.of_user("", FOLDER)
	assert_eq(record.add(&"achievement.a", &"x", false), 1)
	assert_eq(record.add(&"achievement.a", &"x", false), 2)
	assert_eq(record.add(&"achievement.b", &"x", true), 1)
	assert_eq(record.add(&"achievement.b", &"x", true), 1, "the same one again")
	assert_eq(record.add(&"achievement.b", &"y", true), 2)
	record.earn(&"achievement.a")
	record.save()
	var again: AchievementRecord = AchievementRecord.of_user("", FOLDER)
	assert_eq(again.earned(), [&"achievement.a"] as Array[StringName])
	assert_eq(again.progress(&"achievement.a"), 2)
	assert_eq(again.add(&"achievement.b", &"y", true), 2)


func test_accounts_of_a_shared_computer_do_not_earn_for_each_other() -> void:
	var nobody: AchievementRecord = AchievementRecord.of_user("", FOLDER)
	nobody.earn(&"achievement.a")
	nobody.save()
	var first: AchievementRecord = AchievementRecord.of_user("1", FOLDER)
	assert_true(first.is_earned(&"achievement.a"), "takes over what was earned without Steam")
	assert_false(AchievementRecord.of_user("2", FOLDER).is_earned(&"achievement.a"))
	assert_true(AchievementRecord.of_user("1", FOLDER).is_earned(&"achievement.a"))


func test_a_damaged_record_is_an_empty_one() -> void:
	var file: FileAccess = FileAccess.open(FOLDER.path_join("achievements.cfg"), FileAccess.WRITE)
	file.store_string("[earned\nachievement.a=")
	file.close()
	var record: AchievementRecord = AchievementRecord.of_user("", FOLDER)
	assert_eq(record.earned(), [] as Array[StringName])
	for error: GutTrackedError in get_errors():
		error.handled = true
