class_name CombatBody
extends Node
## How an entity takes a hit: resistance, limbs, stagger and knockback. Add it below any
## entity that has a HealthComponent. See docs/features/combat.md.

signal staggered(seconds: float)
signal stagger_ended
signal limb_broken(limb: StringName)

const KEY: StringName = &"combat_body"
const HEAVY_MOVES: Array[StringName] = [MeleeMoveset.HEAVY, MeleeMoveset.CHARGED]
## Below this speed, in world units per second, a push has ended.
const PUSH_MINIMUM: float = 4.0

## A body in content/tuning/combat.json.
@export var profile: StringName = &"default"

## Values of the profile that this one entity replaces, such as {"poise": 35.0}.
var overrides: Dictionary[String, float] = {}

var _limb_damage: Dictionary[StringName, float] = {}
var _poise_lost: float = 0.0
var _since_hit: float = 0.0
var _stagger_left: float = 0.0
var _pin_left: float = 0.0
var _push: Vector2 = Vector2.ZERO
var _wounds: CombatMarks
var _health: HealthComponent = null


static func of(node: Node) -> CombatBody:
	return Components.find(node, KEY) as CombatBody


## Entities that want to be slowed by combat have `var speed_modifiers: Array[Callable]`.
static func add_speed_modifier(entity: Node, modifier: Callable) -> void:
	if entity != null and &"speed_modifiers" in entity:
		(entity.get(&"speed_modifiers") as Array[Callable]).append(modifier)


static func remove_speed_modifier(entity: Node, modifier: Callable) -> void:
	if entity != null and &"speed_modifiers" in entity:
		(entity.get(&"speed_modifiers") as Array[Callable]).erase(modifier)


func _enter_tree() -> void:
	Components.register(self, KEY)


func _ready() -> void:
	_health = HealthComponent.of(self)
	if _health == null:
		push_error("%s needs a HealthComponent" % get_path())
		return
	_health.modifiers.append(_take_hit)
	_health.damaged.connect(_show_wound)
	var entity: Node = Components.entity_of(self)
	add_speed_modifier(entity, speed_multiplier)
	# Characters that react to hits on their own leave that to this component.
	if &"reacts_to_hits" in entity:
		entity.set(&"reacts_to_hits", false)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _physics_process(delta: float) -> void:
	_move_push(delta)
	_since_hit += delta
	_pin_left = maxf(_pin_left - delta, 0.0)
	# Most of a horde has not been hit, and there is nothing to work out for it.
	if _poise_lost > 0.0 and _since_hit >= _number("poise_delay_seconds"):
		_poise_lost = maxf(_poise_lost - _number("poise_recovery_per_second") * delta, 0.0)
	if _stagger_left > 0.0:
		_stagger_left -= delta
		if _stagger_left <= 0.0:
			_stagger_left = 0.0
			stagger_ended.emit()


func is_staggered() -> bool:
	return _stagger_left > 0.0


func stagger(for_seconds: float) -> void:
	_poise_lost = 0.0
	_stagger_left = maxf(_stagger_left, for_seconds)
	staggered.emit(for_seconds)
	var entity: Node = Components.entity_of(self)
	if entity.has_method(&"stagger"):
		entity.call(&"stagger", for_seconds)


## Stagger points it takes to throw it off balance.
func poise() -> float:
	return _number("poise")


## Takes away balance without harm. `down` is a factor on how long the stagger lasts.
func unbalance(points: float, down: float = 1.0) -> void:
	if _health.is_dead() or is_staggered():
		return
	_since_hit = 0.0
	_poise_lost += points
	if _poise_lost >= _number("poise"):
		stagger(_number("stagger_seconds") * down)


func is_broken(limb: StringName) -> bool:
	if not _limb_damage.has(limb):
		return false
	var limbs: Dictionary = _profile()["limbs"]
	if not limbs.has(String(limb)):
		return false
	var limit: float = (limbs[String(limb)] as Dictionary)["health"] as float
	return _limb_damage[limb] >= limit


## Slides the entity over a distance in metres, stopping at walls.
func push(direction: Vector2, metres: float) -> void:
	# With exponential decay the distance covered is the first speed divided by the decay.
	var decay: float = CombatDamage.tuning().number("knockback.decay_per_second")
	_push += direction.normalized() * Units.m(metres) * decay


## For the owner's movement: 0 while staggered, less than 1 with broken legs.
func speed_multiplier() -> float:
	if is_staggered():
		return 0.0
	if is_broken(CombatDamage.LEGS):
		return CombatDamage.tuning().number("limbs.broken_legs_speed")
	if _pin_left > 0.0:
		return CombatDamage.tuning().number("pin.speed")
	return 1.0


## For the owner's own attacks.
func damage_multiplier() -> float:
	if is_broken(CombatDamage.ARMS):
		return CombatDamage.tuning().number("limbs.broken_arms_damage")
	return 1.0


## Clears all harm, for a respawn or a dummy that stands up again.
func restore() -> void:
	if is_instance_valid(_wounds):
		_wounds.clear()
		_wounds = null
	_limb_damage.clear()
	_poise_lost = 0.0
	_push = Vector2.ZERO
	if is_staggered():
		_stagger_left = 0.0
		stagger_ended.emit()


func save_state() -> Dictionary:
	var limbs: Dictionary = {}
	for limb: StringName in _limb_damage:
		limbs[String(limb)] = _limb_damage[limb]
	return {"limbs": limbs}


func load_state(state: Dictionary) -> void:
	restore()
	var limbs: Dictionary = state["limbs"]
	for limb: String in limbs:
		_limb_damage[StringName(limb)] = limbs[limb] as float
	if is_broken(CombatDamage.ARMS) or is_broken(CombatDamage.LEGS):
		_show_wound(null)


func _show_wound(info: DamageInfo) -> void:
	if not is_instance_valid(_wounds):
		_wounds = CombatMarks.attach(Components.entity_of(self))
	if _wounds != null:
		_wounds.update_harm(self, info)


## A HealthComponent modifier, so that hits without damage, such as a shove, count too.
func _take_hit(info: DamageInfo) -> void:
	info.amount *= CombatDamage.resistance(StringName(_profile()["material"] as String), info.type)
	if is_staggered():
		info.amount *= _profile().get("staggered_damage", 1.0) as float
		info.amount *= 1.0 + (info.meta.get(CombatDamage.META_STAGGER_BONUS, 0.0) as float)
	if not CombatDamage.ignores_limbs(info.type):
		_hit_limb(info)
	if info.knockback > 0.0:
		push(info.direction, info.knockback / _number("weight"))
	if info.stagger > 0.0:
		_since_hit = 0.0
		_poise_lost += info.stagger
		if _poise_lost >= _number("poise"):
			var down: float = info.meta.get(CombatDamage.META_DOWN, 1.0) as float
			stagger(_number("stagger_seconds") * down)
		else:
			_hold_up(info)


## A blow too light to throw it off balance still costs it time, less so if it stands firmly.
func _hold_up(info: DamageInfo) -> void:
	var firmness: float = CombatDamage.tuning().number("bodies.default.poise") / _number("poise")
	var share: float = minf(firmness, 1.0)
	_pin_left = maxf(_pin_left, (info.meta.get(CombatDamage.META_PIN, 0.0) as float) * share)
	var delay: float = (info.meta.get(CombatDamage.META_DELAY, 0.0) as float) * share
	var entity: Node = Components.entity_of(self)
	if delay > 0.0 and entity.has_method(&"delay_attack"):
		entity.call(&"delay_attack", delay)


func _hit_limb(info: DamageInfo) -> void:
	var limbs: Dictionary = _profile()["limbs"]
	# A body with one plain hurtbox can still be aimed at by limb.
	if info.limb == &"" and info.meta.has(CombatDamage.META_AIM_LIMB):
		var aimed: StringName = info.meta[CombatDamage.META_AIM_LIMB]
		if limbs.has(String(aimed)):
			info.limb = aimed
	if not limbs.has(String(info.limb)):
		return
	var was_broken: bool = is_broken(info.limb)
	# The limb takes the whole hit. The share that reaches the body depends on the limb.
	var harm: float = info.amount
	if info.meta.get(CombatDamage.META_MOVE, &"") in HEAVY_MOVES:
		harm *= CombatDamage.tuning().number("limbs.heavy_blow_factor")
	_limb_damage[info.limb] = (_limb_damage.get(info.limb, 0.0) as float) + harm
	info.amount *= (limbs[String(info.limb)] as Dictionary)["damage"] as float
	if not was_broken and is_broken(info.limb):
		limb_broken.emit(info.limb)


func _move_push(delta: float) -> void:
	if _push == Vector2.ZERO:
		return
	var body: PhysicsBody2D = Components.entity_of(self) as PhysicsBody2D
	if body != null:
		var collision: KinematicCollision2D = body.move_and_collide(_push * delta)
		if collision != null:
			_push = _push.slide(collision.get_normal())
	_push *= exp(-CombatDamage.tuning().number("knockback.decay_per_second") * delta)
	if _push.length() < PUSH_MINIMUM:
		_push = Vector2.ZERO


func _profile() -> Dictionary:
	return CombatDamage.tuning().table("bodies.%s" % profile)


func _number(key: String) -> float:
	if overrides.has(key):
		return overrides[key]
	return CombatDamage.tuning().number("bodies.%s.%s" % [profile, key])
