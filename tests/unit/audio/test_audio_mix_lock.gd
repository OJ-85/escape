extends GutTest
## The mixing thread has to wait while positional players change, and only then.


## Asks for the lock from another thread, as the mixer does.
class Probe:
	extends Node

	var was_held: bool = false

	var _thread: Thread = Thread.new()
	var _got_it: Semaphore = Semaphore.new()

	func _physics_process(_delta: float) -> void:
		set_physics_process(false)
		_thread.start(_take)
		OS.delay_msec(30)
		was_held = not _got_it.try_wait()

	func finish() -> void:
		_thread.wait_to_finish()

	func _take() -> void:
		AudioServer.lock()
		AudioServer.unlock()
		_got_it.post()


func _is_held_at(priority: int) -> bool:
	var probe: Probe = Probe.new()
	probe.process_physics_priority = priority
	add_child_autofree(probe)
	await wait_physics_frames(3)
	probe.finish()
	return probe.was_held


func test_the_lock_is_held_exactly_while_players_update() -> void:
	assert_true(await _is_held_at(AudioMixLock.PLAYERS))
	assert_false(await _is_held_at(AudioMixLock.TAKE - 1), "free before")
	assert_false(await _is_held_at(AudioMixLock.RETURN + 1), "free after")


func test_every_world_player_updates_under_the_lock() -> void:
	var audio: AudioSystem = Services.audio as AudioSystem
	var voice: int = audio.play_at(&"sfx.world.generator", Vector2.ZERO, Layers.Level.STREET)
	assert_eq(audio.voices()[voice].player.process_physics_priority, AudioMixLock.PLAYERS as int)
	audio.stop_world()


func test_set_volume() -> void:
	var player: AudioStreamPlayer = autofree(AudioStreamPlayer.new())
	AudioMixLock.set_volume(player, -12.0)
	assert_almost_eq(player.volume_db, -12.0, 0.001)
