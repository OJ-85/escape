extends GutTest
## Voices, buses, muffling, limits and volume settings.

const HIT: StringName = &"sfx.combat.hit_blunt"
const LOOP: StringName = &"sfx.world.generator"
const STREET: Layers.Level = Layers.Level.STREET

var _audio: AudioSystem = null
var _world: WorldRoot = null
var _player: Node2D = null


func before_each() -> void:
	_audio = Services.audio as AudioSystem
	_world = WorldRoot.new()
	add_child_autofree(_world)
	_player = _entity(Vector2.ZERO, STREET)
	_player.add_to_group(Groups.PLAYER)


func after_each() -> void:
	Content.tuning(&"audio").clear_overrides()
	Settings.reset_to_default(&"setting.audio.music")
	_audio.stop_world()


func _entity(at: Vector2, level: Layers.Level) -> Node2D:
	var entity: Node2D = Node2D.new()
	entity.add_to_group(Groups.ENTITY)
	entity.add_child(LevelBody.new())
	_world.spawn(entity, at, level)
	return entity


func _wall(at: Vector2) -> void:
	var wall: SandboxWall = (
		(load("res://game/core/sandbox/wall.tscn") as PackedScene).instantiate() as SandboxWall
	)
	wall.size = Vector2(32, 200)
	_world.spawn(wall, at, STREET)
	await wait_physics_frames(2)


func _bus_of(voice: int) -> StringName:
	return _audio.voices()[voice].player.bus


func test_an_unknown_sound_is_silent() -> void:
	assert_eq(_audio.play_at(&"sfx.nowhere", Vector2.ZERO, STREET), AudioService.NO_VOICE)
	_audio.stop(AudioService.NO_VOICE)
	_audio.set_volume(999999, 1.0)
	_audio.play_ui(&"sfx.nowhere")


func test_clear_sounds_use_the_world_bus() -> void:
	var voice: int = _audio.play_at(HIT, Vector2(100, 0), STREET)
	assert_ne(voice, AudioService.NO_VOICE)
	assert_eq(_bus_of(voice), &"World")


func test_a_wall_muffles_and_weakens() -> void:
	await _wall(Vector2(100, 0))
	var voice: int = _audio.play_at(LOOP, Vector2(200, 0), STREET)
	assert_eq(_bus_of(voice), &"WorldMuffled")
	assert_eq(_audio.voices()[voice].loss_db, -5.0)
	_player.global_position = Vector2(200, 300)
	await wait_physics_frames(20)
	assert_eq(_bus_of(voice), &"World", "clear again after walking around the wall")
	assert_almost_eq(_audio.voices()[voice].loss_db, 0.0, 0.01)


func test_other_levels_muffle_more_with_distance() -> void:
	var below: Node2D = _entity(Vector2(50, 0), Layers.Level.BELOW)
	var voice: int = _audio.play_on(LOOP, below)
	assert_eq(_bus_of(voice), &"WorldMuffled")
	assert_eq(_audio.voices()[voice].loss_db, -9.0)
	LevelBody.of(_player).level = Layers.Level.ROOF
	await wait_physics_frames(30)
	assert_almost_eq(_audio.voices()[voice].loss_db, -18.0, 0.01)


func test_rooms_echo() -> void:
	for space: String in ["interior", "sewer", "mine"]:
		var zone: AudioReverbZone = AudioReverbZone.new()
		zone.space = space
		zone.size = Vector2(100, 100)
		_world.spawn(zone, Vector2(0, 300), STREET)
		await wait_physics_frames(2)
		var voice: int = _audio.play_at(HIT, Vector2(0, 300), STREET)
		assert_eq(_bus_of(voice), StringName("Reverb" + space.capitalize()))
		zone.free()
		await wait_physics_frames(2)


func test_a_voice_follows_its_node_and_ends_with_it() -> void:
	var source: Node2D = _entity(Vector2(50, 0), STREET)
	var voice: int = _audio.play_on(LOOP, source)
	source.global_position = Vector2(80, 40)
	await wait_physics_frames(2)
	assert_eq(_audio.voices()[voice].player.global_position, Vector2(80, 40))
	source.free()
	await wait_physics_frames(6)
	assert_false(_audio.voices().has(voice))


func test_stop_fades_out() -> void:
	var voice: int = _audio.play_at(LOOP, Vector2.ZERO, STREET)
	_audio.stop(voice, 0.5)
	await wait_physics_frames(15)
	assert_between(_audio.voices()[voice].fade, 0.3, 0.7)
	await wait_physics_frames(20)
	assert_false(_audio.voices().has(voice))


func test_far_one_shots_are_skipped_but_loops_wait() -> void:
	var far: Vector2 = Vector2(Units.m(200.0), 0)
	assert_eq(_audio.play_at(HIT, far, STREET), AudioService.NO_VOICE)
	assert_ne(_audio.play_at(LOOP, far, STREET), AudioService.NO_VOICE)


func test_the_nearest_sounds_win_when_there_are_too_many() -> void:
	var tuning: TuningTable = Content.tuning(&"audio")
	tuning.override("voices.world", 3)
	tuning.override("voices.same_sound", 99)
	var voices: Array[int] = []
	for x: int in [30, 10, 20]:
		voices.append(_audio.play_at(HIT, Vector2(x, 0), STREET))
	assert_eq(_audio.play_at(HIT, Vector2(40, 0), STREET), AudioService.NO_VOICE)
	assert_ne(_audio.play_at(HIT, Vector2(5, 0), STREET), AudioService.NO_VOICE)
	assert_false(_audio.voices().has(voices[0]), "the furthest made room")
	assert_eq(_audio.voices().size(), 3)


func test_one_sound_cannot_fill_every_voice() -> void:
	for _index: int in 12:
		_audio.play_at(HIT, Vector2.ZERO, STREET)
	assert_eq(_audio.voices().size(), Content.tuning(&"audio").integer("voices.same_sound"))


func test_settings_drive_the_buses() -> void:
	var bus: int = AudioServer.get_bus_index(&"Music")
	Settings.set_value(&"setting.audio.music", 0.5)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5), 0.01)
	Settings.set_value(&"setting.audio.music", 0.0)
	assert_true(AudioServer.is_bus_mute(bus))
	Settings.set_value(&"setting.audio.music", 1.0)
	assert_false(AudioServer.is_bus_mute(bus))


func test_every_defined_sound_has_a_file() -> void:
	for def: ContentDef in Content.registry(&"sounds").all():
		var assets: Array[StringName] = (def as AudioSoundDef).variants
		for id: StringName in assets if not assets.is_empty() else [def.id]:
			assert_not_null(Assets.sound(id), id)


func test_loops_survive_the_import() -> void:
	for id: StringName in [LOOP, &"sfx.world.fire", &"sfx.ambience.wind", &"music.millrace.siege"]:
		assert_true(AudioSystem.is_loop(Assets.sound(id)), id)
	assert_false(AudioSystem.is_loop(Assets.sound(&"sfx.world.door")))
