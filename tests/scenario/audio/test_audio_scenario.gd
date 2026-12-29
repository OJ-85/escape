extends ScenarioTest
## Sound in play: footsteps, walls, night ambience and music that follows the danger.


func _audio() -> AudioSystem:
	return Services.audio as AudioSystem


func _count(id: StringName) -> int:
	var count: int = 0
	for voice: AudioVoice in _audio().voices().values():
		count += int(voice.def.id == id)
	return count


func test_walking_makes_footsteps() -> void:
	await open_sandbox("audio/yard")
	assert_eq(_count(&"sfx.player.step"), 0)
	await hold(&"move_down", 1.0)
	assert_gt(_count(&"sfx.player.step"), 0)


func test_walking_around_the_wall_clears_the_generator() -> void:
	await open_sandbox("audio/yard")
	var generator: AudioSandboxSource = (
		sandbox.world.find_child("Generator", true, false) as AudioSandboxSource
	)
	var voice: AudioVoice = _audio().voices()[generator.voice]
	assert_eq(voice.player.bus, &"WorldMuffled")
	assert_true(await walk_to(Vector2(60, 160)))
	assert_true(await walk_to(Vector2(300, 160)))
	await seconds(0.2)
	assert_eq(voice.player.bus, &"World")


func test_leaving_the_world_ends_its_sounds() -> void:
	await open_sandbox("audio/yard")
	assert_gt(_audio().voices().size(), 0)
	sandbox.free()
	assert_eq(_audio().voices().size(), 0)
	assert_eq(_audio().music.suite, &"")


func test_ambience_follows_time_and_place() -> void:
	await open_sandbox("audio/yard")
	var beds: AudioAmbience = _audio().ambience
	assert_eq(beds.wanted(AudioWorld.WIND), 1.0)
	assert_eq(beds.wanted(AudioWorld.NIGHT), 0.0)
	GameClock.advance_to_hour(23.5)
	await seconds(0.5)
	assert_eq(beds.wanted(AudioWorld.NIGHT), 1.0)
	sandbox.player.global_position = Vector2(-300, 160)
	await seconds(0.5)
	assert_eq(beds.wanted(AudioWorld.INTERIOR), 1.0)
	assert_lt(beds.wanted(AudioWorld.NIGHT), 0.5)


func test_music_follows_the_danger() -> void:
	await open_sandbox("audio/yard")
	var music: AudioMusic = _audio().music
	assert_gt(music.wanted(&"explore"), 0.0)
	assert_eq(music.wanted(&"chase"), 0.0)
	var hunter: Node = Node.new()
	Events.senses.player_noticed.emit(hunter)
	await seconds(0.4)
	assert_eq(music.wanted(&"chase"), 1.0)
	assert_eq(music.wanted(&"explore"), 0.0)
	hunter.free()
	await seconds(0.4)
	assert_eq(music.wanted(&"chase"), 0.0, "a hunter that is gone no longer hunts")
	assert_eq(music.wanted(&"tension"), 1.0, "still uneasy")
	Events.hideout.siege_started.emit(&"hideout.test")
	await seconds(0.4)
	assert_eq(music.wanted(&"siege"), 1.0)
	Events.hideout.siege_ended.emit(&"hideout.test")
	await seconds(Content.tuning(&"audio").number("music.uneasy_seconds") + 0.4)
	assert_eq(music.wanted(&"siege"), 0.0)
	assert_eq(music.wanted(&"explore"), 0.0, "silence after a hunt")


func test_calm_music_ends_and_silence_follows() -> void:
	await open_sandbox("audio/yard")
	var music: AudioMusic = _audio().music
	await seconds(0.4)
	assert_gt(music.wanted(&"explore"), 0.0, "arriving brings music")
	Content.tuning(&"audio").override("music.passes.seconds", 1.0)
	GameClock.advance_to_hour(22.5)
	await seconds(0.4)
	assert_eq(music.wanted(&"explore"), 0.0, "nothing plays just before night")
	assert_eq(music.wanted(&"tension"), 0.0)
	Content.tuning(&"audio").clear_overrides()


func test_music_gives_way_to_a_scream() -> void:
	await open_sandbox("audio/yard")
	var music: AudioMusic = _audio().music
	await seconds(3.0)
	var calm: AudioStreamPlayer = music.get_child(0) as AudioStreamPlayer
	var before: float = calm.volume_db
	Services.audio.play_on(&"sfx.infected.shrieker_scream", sandbox.player)
	await seconds(0.3)
	var lost: float = before - calm.volume_db
	assert_between(lost, 4.0, 6.0)
	await seconds(5.0)
	assert_almost_eq(calm.volume_db, before, 0.1)
