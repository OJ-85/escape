extends GutTest
## The words for sounds: own ones, those put together, and sounds that need none.


func test_a_sound_with_its_own_text() -> void:
	assert_eq(AccessCaptionText.of(&"sfx.infected.shrieker_scream"), "Shrieker screams")


func test_a_voice_is_put_together() -> void:
	assert_eq(AccessCaptionText.of(&"sfx.infected.husk_notice"), "Husk is alerted")
	assert_eq(AccessCaptionText.of(&"sfx.infected.den_brood_attack"), "Brood attacks")
	assert_eq(AccessCaptionText.of(&"sfx.humans.trooper_notice"), "Soldier is alerted")


func test_the_borrowed_voice_does_not_give_itself_away() -> void:
	for sound: StringName in [&"sfx.infected.caller_call", &"sfx.infected.caller_step"]:
		assert_false(AccessCaptionText.of(sound).contains("Caller"), sound)


func test_what_the_player_does_needs_no_words() -> void:
	for sound: StringName in [&"sfx.ui.move", &"sfx.player.run", &"sfx.step.wood"]:
		assert_eq(AccessCaptionText.of(sound), "", sound)


func test_an_unknown_sound_is_left_out() -> void:
	assert_eq(AccessCaptionText.of(&"sfx.nothing.like_it"), "")
