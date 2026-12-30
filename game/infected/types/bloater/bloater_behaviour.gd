extends InfectedTypeBehaviour
## A slow bag of gas. However it dies it bursts, and the gas raises the Viral Load of whoever
## breathes it. Badly hurt and close to its prey, it swells and bursts on purpose. So kill it
## from afar, or wear a respirator.

const SWELL: float = 0.45
const THROB: float = 0.07
const THROBS: float = 6.0


func wants_special(target: Node2D) -> bool:
	var health: HealthComponent = HealthComponent.of(body)
	var is_hurt: bool = health.health <= health.max_health * body.def.param("swell_below_share")
	return is_hurt and _distance_m(target) <= body.def.param("swell_reach_m")


func enter(state: Infected.State) -> void:
	super(state)
	if state == Infected.State.DEAD:
		_burst()


func act(delta: float) -> void:
	super(delta)
	if body.rig() == null:
		return
	# It throbs faster the nearer it is to bursting.
	var share: float = special_share()
	var throb: float = THROB * share * sin(share * share * THROBS * TAU)
	body.rig().scale = Vector2.ONE * (1.0 + SWELL * share + throb)


func _special_begins() -> void:
	var health: HealthComponent = HealthComponent.of(body)
	health.apply_damage(DamageInfo.create(health.max_health * 10.0, DamageInfo.FALL))


func _burst() -> void:
	var level: Layers.Level = LevelBody.level_of(body)
	var at: Vector2 = body.global_position
	NoiseEmitter.of(body).emit_noise(&"noise.infected.burst")
	Events.fx.effect_requested.emit(&"fx.infected.burst", at, level, {})
	GasCloud.release(body.get_tree(), at, level)
