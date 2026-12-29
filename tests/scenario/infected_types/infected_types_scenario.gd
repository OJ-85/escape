class_name InfectedTypesScenario
extends ScenarioTest
## Helpers for the scenarios of the special infected, played in the yard at night.


func open_yard() -> void:
	await open_sandbox("infected/types_yard")
	await bot.navigation_settled()


func player() -> PlayerController:
	return sandbox.player as PlayerController


func place_player(at: Vector2) -> void:
	player().place(at, Layers.Level.STREET)


func spawn(id: StringName, at: Vector2, facing: float = 0.0) -> Infected:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var infected: Infected = system.spawn(id, at, Layers.Level.STREET, &"", true)
	infected.rotation = facing
	await wait_physics_frames(3)
	return infected


## Sends it after the player at once.
func hunt(infected: Infected) -> void:
	infected.perception.alert_to(player())
	infected.set_state(Infected.State.CHASE)


func health_of(entity: Node) -> HealthComponent:
	return HealthComponent.of(entity)


## A blow from the player, through the hurtbox like every other.
func hit(infected: Infected, amount: float, type: StringName = DamageInfo.BLUNT) -> void:
	var info: DamageInfo = DamageInfo.create(amount, type, player(), &"player")
	(infected.get_node("Hurtbox") as Hurtbox).receive(info)


func kill(infected: Infected) -> void:
	health_of(infected).apply_damage(DamageInfo.create(100000.0, DamageInfo.FALL))


func rig_of(infected: Infected) -> ArtRig:
	return infected.find_children("*", "ArtRig", false, false)[0] as ArtRig


## Whether something slows the player to a crawl.
func is_held() -> bool:
	var factor: float = 1.0
	for modifier: Callable in player().speed_modifiers:
		factor *= modifier.call() as float
	return factor < 0.5


func noise_at(at: Vector2, radius_m: float) -> NoiseEvent:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.radius_m = radius_m
	return noise
