class_name ViralBody
extends Node
## Carries out what the state of the infection does to the player's body and senses.

## Damage type of the sun on somebody who is turning.
const SUNLIGHT: StringName = &"sunlight"
const LOST_TYPE: StringName = &"pallor"
const CALM: Array[Infected.State] = [
	Infected.State.DORMANT, Infected.State.IDLE, Infected.State.INVESTIGATE
]
const COMMON: StringName = &"common"

## The factor that is on the player's maximum health now. Saved, because the maximum is too.
var health_factor: float = 1.0
## Seconds left before the player is lost, while the load is full.
var lost_left: float = 0.0

var _sight_factor: float = 1.0
var _night_vision: float = 0.0
var _senses: SensesSystem = null
var _infected: InfectedSystem = null
## Until when each infected attacks the player anyway, in _seconds, by instance ID.
var _provoked: Dictionary[int, float] = {}
var _seconds: float = 0.0
var _until_burn: float = 0.0
var _bled_for: float = 0.0

@onready var _load: ViralLoad = get_parent() as ViralLoad
@onready var _player: Node2D = Components.entity_of(self) as Node2D
@onready var _health: HealthComponent = HealthComponent.of(self)


func _ready() -> void:
	# A run saved with a full load starts the count again.
	lost_left = ViralLoad.tuning().number("lost.seconds")
	CombatBody.add_speed_modifier(_player, _load.effect.bind(&"speed"))
	if _player is PlayerController:
		var controller: PlayerController = _player as PlayerController
		controller.modifiers.stamina_regen.append(_load.effect.bind(&"stamina_regen"))
	# WeaponHands sets the scale at the same signal, and was added to the player earlier.
	var melee: MeleeAttacker = MeleeAttacker.of(self)
	if melee != null:
		melee.move_started.connect(_on_move_started)
	Events.combat.entity_damaged.connect(_on_entity_damaged)
	Events.combat.entity_died.connect(_on_entity_died)
	Events.hideout.slept.connect(_on_slept)
	Events.player.respawned.connect(_on_respawned)
	Events.senses.noise_emitted.connect(_on_noise)
	Events.world.phase_changed.connect(_on_phase_changed)


func _exit_tree() -> void:
	if is_instance_valid(_infected):
		_infected.target_rules.erase(_may_target)
	_infected = null
	_set_senses(1.0, 0.0)


func _physics_process(delta: float) -> void:
	_seconds += delta
	_join_infected()
	_burn(delta)
	_knit(delta)
	_count_down(delta)


## Called by ViralLoad after every look at the meter.
func apply() -> void:
	var wanted: float = _load.effect(&"max_health")
	if not is_equal_approx(wanted, health_factor) and not _health.is_dead():
		# Keeps the share of health, so crossing back and forth neither heals nor hurts.
		_health.max_health *= wanted / health_factor
		health_factor = wanted
	_set_senses(1.0 - _load.effect(&"glare") * sun(), _load.effect(&"night_vision"))


## How much daylight falls on the player, from 0 to 1.
func sun() -> float:
	var sensor: LightSensor = LightSensor.of(self)
	if sensor == null:
		return 0.0
	var sunlight: float = InfectedSystem.sunlight_at(GameClock.phase(), GameClock.phase_progress())
	return sunlight * sensor.exposure


func is_provoked(infected: Node) -> bool:
	return _provoked.get(infected.get_instance_id(), 0.0) > _seconds


# --- Senses


## Others may change the same two values, so only the difference is written.
func _set_senses(sight_factor: float, night_vision: float) -> void:
	var senses: SensesSystem = SensesSystem.current(get_tree()) if is_inside_tree() else null
	if senses != _senses:
		_senses = senses
		_sight_factor = 1.0
		_night_vision = 0.0
	if _senses == null:
		return
	_senses.sight_scale *= sight_factor / _sight_factor
	_senses.field.night_vision += night_vision - _night_vision
	_sight_factor = sight_factor
	_night_vision = night_vision


# --- Infected


func _join_infected() -> void:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	if system != _infected:
		_infected = system
		if system != null:
			system.target_rules.append(_may_target)


## Common infected take the player for one of their own from a distance, until one of them is
## hurt or the player is loud. The ones that the night sends know whom they were sent for.
func _may_target(infected: Infected, target: Node2D) -> bool:
	if target != _player or _load.effect(&"unnoticed") <= 0.0:
		return true
	if not infected.def.has_tag(COMMON) or is_provoked(infected):
		return true
	var arm: float = Units.m(ViralLoad.tuning().number("unnoticed.arm_m"))
	if infected.global_position.distance_to(target.global_position) <= arm:
		return true
	var director: NightDirector = NightDirector.current(get_tree())
	return director != null and director.has_sent(infected)


func _provoke(infected: Node) -> void:
	var anger: float = ViralLoad.tuning().number("unnoticed.provoked_seconds")
	_provoked[infected.get_instance_id()] = _seconds + anger * _load.effect(&"provoke")


## Their own kind does not shoot, smash glass or run.
func _on_noise(noise: NoiseEvent) -> void:
	if noise.source != _player or _load.effect(&"unnoticed") <= 0.0:
		return
	if noise.radius_m < ViralLoad.tuning().number("unnoticed.loud_m"):
		return
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.system != null:
			if infected.perception.loudness_of(noise) > 0.0:
				_provoke(infected)


## The longer one lives among them, the further it goes.
func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if to == GameClock.DAWN and _load.is_at_least(ViralLoad.KIN):
		_load.add(ViralLoad.tuning().number("unnoticed.points_per_night"))


func _on_entity_damaged(entity: Node, info: DamageInfo) -> void:
	if not is_instance_valid(info.source) or info.source != _player or not entity is Infected:
		return
	var reach: float = Units.m(ViralLoad.tuning().number("unnoticed.provoked_m"))
	var place: Vector2 = (entity as Node2D).global_position
	for id: int in _provoked.keys():
		if _provoked[id] <= _seconds:
			_provoked.erase(id)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and (node as Node2D).global_position.distance_to(place) <= reach:
			_provoke(node)
	# It took the player for a friend when the blow fell, and knows better now.
	var hurt: Infected = entity as Infected
	if _load.effect(&"unnoticed") > 0.0 and hurt.def != null and hurt.state in CALM:
		hurt.perception.alert_to(_player)
		hurt.set_state(Infected.State.CHASE)


func _on_entity_died(entity: Node, info: DamageInfo) -> void:
	if entity is Infected and SkillSources.is_by_player(info):
		_health.heal(_load.effect(&"kill_health"))


# --- Strength


func _on_move_started(_move: StringName) -> void:
	var moveset: MeleeMoveset = MeleeAttacker.of(self).moveset
	var hands: WeaponHands = WeaponHands.of(self)
	var base: float = moveset.damage_scale if hands != null and hands.weapon != null else 1.0
	moveset.damage_scale = base * _load.effect(&"melee_damage")


# --- Harm and rest


## The sun hurts but never kills by itself.
func _burn(delta: float) -> void:
	var per_second: float = _load.effect(&"daylight_damage_per_second")
	var tuning: TuningTable = ViralLoad.tuning()
	if per_second <= 0.0 or sun() < tuning.number("daylight.least_sun"):
		_until_burn = tuning.number("daylight.tick_seconds")
		return
	_until_burn -= delta
	if _until_burn > 0.0:
		return
	_until_burn = tuning.number("daylight.tick_seconds")
	var spare: float = _health.health - tuning.number("daylight.leaves_health")
	if spare > 0.0:
		var amount: float = minf(per_second * _until_burn, spare)
		_health.apply_damage(DamageInfo.create(amount, SUNLIGHT))


## A mutation closes cuts after a while.
func _knit(delta: float) -> void:
	var seconds: float = _load.effect(&"bleed_stop_seconds")
	var wounds: CombatWounds = CombatWounds.of(self)
	if seconds <= 0.0 or wounds == null or not wounds.has(CombatWounds.BLEEDING):
		_bled_for = 0.0
		return
	_bled_for += delta
	if _bled_for >= seconds:
		wounds.treat(CombatWounds.BLEEDING)


## A full load is the end, but leaves a moment to take a suppressant.
func _count_down(delta: float) -> void:
	if _load.state != ViralLoad.LOST or _health.is_dead():
		lost_left = ViralLoad.tuning().number("lost.seconds")
		return
	lost_left -= delta
	if lost_left > 0.0:
		return
	lost_left = ViralLoad.tuning().number("lost.seconds")
	var factions: Factions = Factions.current(get_tree())
	var lost: Dictionary = ViralLoad.tuning().table("lost")
	if factions != null and factions.is_at_least(StringName(lost["ally"] as String), &"allied"):
		Events.progress.ending_reached.emit(StringName(lost["ending"] as String))
	else:
		_health.apply_damage(DamageInfo.create(_health.max_health * 100.0, LOST_TYPE))


func _on_slept(_hideout_id: StringName, hours: float) -> void:
	var tuning: TuningTable = ViralLoad.tuning()
	var sensor: LightSensor = LightSensor.of(self)
	if sensor == null or sensor.uv < tuning.number("uv_sleep.least_uv"):
		return
	var share: float = clampf(hours / tuning.number("uv_sleep.full_hours"), 0.0, 1.0)
	_load.add(-tuning.number("uv_sleep.points") * share)


## Coming back with a full load would only kill again, and as somebody turning there is hardly a
## way back up: less health, no trade, and a sun that burns.
func _on_respawned(_who: Node2D) -> void:
	var limit: float = ViralLoad.tuning().number("lost.load_after_respawn")
	if _load.amount() > limit:
		_load.add(limit - _load.amount())
