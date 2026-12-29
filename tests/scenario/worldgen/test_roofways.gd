extends ScenarioTest
## The ways between the roofs of a region, played by the bot.

const PLACES: Array[String] = ["block_b", "block_c", "block_d", "block_a"]


func _open(run_seed: int) -> void:
	sandbox = Bot.load_sandbox("worldgen/roofs")
	sandbox.run_seed = run_seed
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)


func test_the_bot_visits_every_roof_without_touching_the_street() -> void:
	var legs: Dictionary[String, int] = {}
	for run_seed: int in [1, 2, 3, 4]:
		await _open(run_seed)
		var plan: RegionPlan = sandbox.get(&"plan") as RegionPlan
		var locations: Array[MapLocation] = []
		locations.assign(get_tree().get_nodes_in_group(MapLocation.GROUP))
		var runner: RoofRunner = RoofRunner.new(bot, plan, locations)
		var home: RegionPlace = plan.place(&"location.worldgen.block_a")
		var start: Vector2 = plan.cell_to_world(home.cell + Vector2i(12, 12))
		sandbox.player.call(&"place", start, Layers.Level.ROOF)
		WorldStreamer.current(get_tree()).load_now(start)
		for place_name: String in PLACES:
			var place: RegionPlace = plan.place(StringName("location.worldgen." + place_name))
			if not await runner.run(place.cell + Vector2i(12, 12)):
				fail_test("seed %d to %s: %s" % [run_seed, place_name, runner.problem])
				return
		for kind: String in runner.legs:
			legs[kind] = legs.get(kind, 0) + runner.legs[kind]
		sandbox.free()
	for kind: String in legs:
		assert_gt(legs[kind], 0, "the bot had to %s" % kind)
