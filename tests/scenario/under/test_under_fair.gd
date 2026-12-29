extends ScenarioTest
## The whole gallery with everybody in it, played by a bot with an ordinary weapon.

const TRIES: int = 3


func test_an_ordinary_player_can_get_through() -> void:
	var escaped: int = 0
	for attempt: int in TRIES:
		sandbox = Bot.load_sandbox("under")
		sandbox.run_seed = attempt + 1
		bot = Bot.new(get_tree())
		add_child_autofree(sandbox)
		await wait_physics_frames(30)
		var system: UnderSystem = UnderSystem.current(get_tree())
		var runner: UnderRunner = UnderRunner.new(bot)
		Debug.execute("equip baseball_bat")
		Debug.execute("give bandage 3")
		for number: int in [1, 2, 3]:
			if not await runner.fight_open(number):
				break
			gut.p(
				(
					"seed %d fall %d: health %d, air %.2f"
					% [
						attempt + 1,
						number,
						HealthComponent.of(bot.player).health,
						system.air_share()
					]
				)
			)
		var taken: float = await runner.run_for_it() if system.is_collapsing() else -1.0
		gut.p("seed %d: %.1f s" % [attempt + 1, taken])
		escaped += int(taken > 0.0)
		sandbox.free()
	assert_gt(escaped, 0)
