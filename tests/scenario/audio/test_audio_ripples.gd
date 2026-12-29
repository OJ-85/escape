extends ScenarioTest
## Ripples appear for unseen sounds only, and point at them.

const MAXIMUM_ERROR_DEGREES: float = 5.0

var _ripples: AudioRipples = null
var _source: Node2D = null


func _open() -> void:
	await open_sandbox("audio/yard")
	_ripples = sandbox.find_children("*", "AudioRipples", true, false)[0] as AudioRipples
	# The bottle of the sandbox would add ripples of its own.
	sandbox.world.find_child("Bottle", true, false).free()
	_source = (
		(load("res://game/audio/audio_sandbox_source.tscn") as PackedScene).instantiate() as Node2D
	)
	_source.set(&"every_seconds", 1000.0)
	sandbox.world.spawn(_source, Vector2.ZERO, Layers.Level.STREET)


func _noise(id: StringName, at: Vector2) -> void:
	_source.global_position = at
	NoiseEmitter.of(_source).emit_noise(id)


## The angle on the screen between the ripple and its source, both seen from the player.
func _error_degrees(ripple: AudioRipples.Ripple) -> float:
	var to_screen: Transform2D = _ripples.get_viewport().get_canvas_transform()
	var player: Vector2 = to_screen * sandbox.player.global_position
	var mark: Vector2 = _ripples.get_global_transform_with_canvas() * _ripples.mark_position(ripple)
	var wanted: Vector2 = to_screen * _source.global_position - player
	return absf(rad_to_deg(wanted.angle_to(mark - player)))


func test_ripples_point_at_their_source() -> void:
	await _open()
	for index: int in 12:
		# Beyond the range of sight, and within the 45 metres of a gunshot.
		var away: Vector2 = Vector2.from_angle(TAU * index / 12.0) * Units.m(20.0)
		_noise(&"noise.gunshot", sandbox.player.global_position + away)
		assert_eq(_ripples.ripples().size(), 1)
		assert_lt(_error_degrees(_ripples.ripples()[0]), MAXIMUM_ERROR_DEGREES)
		await seconds(1.5)
		assert_eq(_ripples.ripples().size(), 0, "it fades away")


func test_a_ripple_still_points_right_after_the_player_moved() -> void:
	await _open()
	_noise(&"noise.gunshot", Vector2(-Units.m(20.0), 0))
	await hold(&"move_down", 0.8)
	assert_gt(sandbox.player.global_position.y, 60.0)
	assert_lt(_error_degrees(_ripples.ripples()[0]), MAXIMUM_ERROR_DEGREES)


func test_visible_sources_make_no_ripple() -> void:
	await _open()
	var ahead: Vector2 = Vector2.from_angle(sandbox.player.global_rotation)
	_noise(&"noise.door_kick", sandbox.player.global_position + ahead * Units.m(3.0))
	assert_eq(_ripples.ripples().size(), 0, "in front of the player")
	_noise(&"noise.door_kick", sandbox.player.global_position - ahead * Units.m(3.0))
	assert_eq(_ripples.ripples().size(), 1, "behind the player's back")


func test_walls_hide_the_source() -> void:
	await _open()
	sandbox.player.global_position = Vector2(100, -80)
	await seconds(0.1)
	_noise(&"noise.door_kick", Vector2(230, -80))
	assert_eq(_ripples.ripples().size(), 1)


func test_out_of_earshot_and_own_noises_are_not_drawn() -> void:
	await _open()
	_noise(&"noise.walk", Vector2(-Units.m(4.0), 0))
	assert_eq(_ripples.ripples().size(), 0, "a step carries 3 metres")
	NoiseEmitter.of(sandbox.player).emit_noise(&"noise.gunshot")
	assert_eq(_ripples.ripples().size(), 0, "the player's own")


func test_a_noise_and_its_sound_make_one_ripple() -> void:
	await _open()
	var at: Vector2 = Vector2(-Units.m(6.0), 0)
	_noise(&"noise.door_kick", at)
	Services.audio.play_at(&"sfx.infected.husk_notice", at, Layers.Level.STREET)
	assert_eq(_ripples.ripples().size(), 1)
	Services.audio.play_at(
		&"sfx.infected.husk_notice", Vector2(0, Units.m(16.0)), Layers.Level.STREET
	)
	assert_eq(_ripples.ripples().size(), 2, "a cry from somewhere else")
