class_name HumansScenario
extends ScenarioTest
## Base of the scenarios with human enemies.


func add(id: StringName, at_m: Vector2) -> HumanUnit:
	return (sandbox as HumansSandbox).add_enemy(id, at_m) as HumanUnit


func add_infected(id: StringName, at_m: Vector2) -> Infected:
	return (sandbox as HumansSandbox).add_enemy(id, at_m) as Infected


## Out of sight of everybody, for fights that are none of the player's business.
func hide_player() -> void:
	sandbox.player.global_position = Vector2(-780, -530)


func until(condition: Callable, time_limit: float) -> bool:
	return await bot.wait_until(condition, time_limit)


func player_health() -> HealthComponent:
	return HealthComponent.of(sandbox.player)
