extends SimModel
## Once a night, the rested player meets one infected in the open. Shows how dangerous a
## single enemy is, and what a kill costs.

const HOUR: int = 23
const TIME_LIMIT: float = 60.0
const ENEMIES: Array[StringName] = [&"enemy.husk", &"enemy.husk", &"enemy.sprinter"]
const PLAYER_AT: Vector2 = Vector2(-400, 0)
const DISTANCE_M: float = 6.0

var _result: Dictionary[String, Variant] = {}


func begin() -> void:
	Debug.execute("infected kill")


func on_hour(hour: int) -> void:
	if hour != HOUR:
		return
	var bot: Bot = simulation.bot
	var player: PlayerController = bot.player as PlayerController
	Debug.execute("refresh")
	player.place(PLAYER_AT, Layers.Level.STREET)
	var random: RandomNumberGenerator = Rng.stream(&"simulation")
	var enemy_id: StringName = ENEMIES[random.randi() % ENEMIES.size()]
	var offset: Vector2 = Vector2.from_angle(random.randf() * TAU) * Units.m(DISTANCE_M)
	var system: InfectedSystem = InfectedSystem.current(bot.tree)
	var enemy: Infected = system.spawn(enemy_id, PLAYER_AT + offset, Layers.Level.STREET)
	await bot.frames(2)
	var start: int = Engine.get_physics_frames()
	var won: bool = await bot.fight(enemy, TIME_LIMIT, simulation.skill)
	var health: HealthComponent = HealthComponent.of(player)
	_result = {
		"enemy": String(enemy_id),
		"won": won,
		"seconds": float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second,
		"health_lost": health.max_health - health.health,
	}
	# One that won would come back tomorrow.
	Debug.execute("infected kill")
	Debug.execute("refresh")


func end_day() -> Dictionary[String, Variant]:
	return _result
