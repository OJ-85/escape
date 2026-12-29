extends GutTest
## Nobody may read "[your name]" in the credits.


func test_unfilled_names_and_empty_sections_are_left_out() -> void:
	var sections: Array = [
		{"title_key": "a", "names": ["[Name]"]},
		{"title_key": "b", "names": ["[Name]", "Barlow"]},
	]
	var filled: Array[Dictionary] = CreditsData.filled(sections)
	assert_eq(filled.size(), 1)
	assert_eq(filled[0]["names"], ["Barlow"])


func test_the_credits_of_the_game_hold_no_brackets() -> void:
	assert_false(JSON.stringify(CreditsData.read()["sections"]).contains('["['))
	assert_gt((CreditsData.read()["sections"] as Array).size(), 0)
