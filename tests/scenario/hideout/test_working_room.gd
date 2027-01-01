extends ScenarioTest


func before_each() -> void:
	await open_sandbox("hideout")
	Debug.execute("hideout claim")
	Debug.execute("hideout fuel 10")


func after_each() -> void:
	GameClock.reset()
	super()


func test_a_restored_shock_trap_has_a_pilot_and_arcs_even_as_power_fails() -> void:
	var world := (sandbox as HideoutSandbox).world
	var at := Vector2(40, 150)
	var trap: HideoutTrap = HideoutFitting.place(
		world, &"fitting.trap_spikes", at, Layers.Level.STREET
	)
	var shock: HideoutTrap = HideoutFitting.place(
		world, &"fitting.trap_shock", at, Layers.Level.STREET
	)
	var state := shock.save_state()
	shock.free()
	trap.load_state(state)
	await bot.frames(2)
	assert_false(trap._coil.running)
	Debug.execute("hideout on")
	await bot.frames(2)
	assert_true(trap._coil.running)
	var husk := InfectedSystem.current(get_tree()).spawn(&"enemy.husk", at, Layers.Level.STREET)
	trap.go_off(husk)
	trap.home().power.cut(5.)
	await bot.frames(2)
	assert_false(trap._coil.running)
	assert_gt(trap._coil.arc, 0.)
	await bot.seconds(.6)
	assert_eq(trap._coil.arc, 0.)
	assert_eq(trap.get_node("Visual").get_child_count(), 1)


func test_closed_jaws_keep_the_rag_on_load_then_clear_it_on_rearm() -> void:
	var world := (sandbox as HideoutSandbox).world
	var at := Vector2(-20, 150)
	var trap: HideoutTrap = HideoutFitting.place(
		world, &"fitting.trap_jaws", at, Layers.Level.STREET
	)
	var husk := InfectedSystem.current(get_tree()).spawn(&"enemy.husk", at, Layers.Level.STREET)
	trap.go_off(husk)
	assert_eq(trap.get_node("Visual").get_child_count(), 4)
	trap.load_state(trap.save_state())
	await bot.frames(3)
	assert_eq(trap.get_node("Visual").get_child_count(), 2)
	assert_true(trap.rearm(bot.player))
	assert_eq(trap.get_node("Visual").get_child_count(), 1)
