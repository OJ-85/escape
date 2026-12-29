extends GutTest
## The lessons as data: every situation exists, every text is there and every hint is short.

## A hint is read while something happens, so it has to fit on one line.
const LONGEST: int = 62


func test_lessons_use_known_situations_actions_and_texts() -> void:
	var known: Array[StringName] = TutorialSituations.names()
	assert_has(known, &"can_vault")
	assert_does_not_have(known, &"holds", "it takes an argument, so it is not a situation")
	var lessons: Array[TutorialLesson] = TutorialLesson.all()
	assert_gt(lessons.size(), 10)
	var ids: Array[StringName] = []
	ids.assign(lessons.map(func(lesson: TutorialLesson) -> StringName: return lesson.id))
	for lesson: TutorialLesson in lessons:
		assert_has(known, lesson.situation, lesson.id)
		if lesson.goal != &"":
			assert_has(known, lesson.goal, lesson.id)
		assert_false(lesson.actions.is_empty() and lesson.goal == &"", "%s can end" % lesson.id)
		for action: StringName in lesson.actions:
			assert_true(InputMap.has_action(action), "%s: %s" % [lesson.id, action])
		for before: StringName in lesson.after:
			assert_has(ids, before, lesson.id)
		var text: String = Localization.text(lesson.text_key)
		assert_ne(text, String(lesson.text_key), "%s has a text" % lesson.id)
		assert_lte(text.length(), LONGEST, "%s is short" % lesson.id)


func test_what_is_over_is_saved() -> void:
	var system: TutorialSystem = autofree(TutorialSystem.new()) as TutorialSystem
	system.finish(&"walk")
	system.situations.walked_m = 12.0
	var state: Dictionary = system.save_state()
	var other: TutorialSystem = autofree(TutorialSystem.new()) as TutorialSystem
	other.load_state(state)
	assert_true(other.is_over(&"walk"))
	assert_false(other.is_over(&"torch"))
	assert_eq(other.situations.walked_m, 12.0)
	other.reset()
	assert_false(other.is_over(&"walk"))
