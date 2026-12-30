class_name MeleeAttacker
extends Node2D
## Swings, shoves and blocks for any entity. Players drive it from input, others from their
## behaviour. Its own global rotation is the direction of attack.

signal state_changed(state: State)
signal move_started(move: StringName)
signal move_landed(target: Node, info: DamageInfo)
signal blocked(info: DamageInfo)
signal guard_broken
## The guard went up just in time. Whoever struck is off balance now.
signal parried(attacker: Node)
## A blow knocked a heavy attack out of the hands before it could land.
signal interrupted
## An attack was refused for lack of stamina.
signal exhausted

enum State { IDLE, CHARGE, WINDUP, ACTIVE, RECOVERY, BLOCK, STAGGER }

const KEY: StringName = &"melee_attacker"
## The physics server needs this long to find overlaps. See Hitbox.activate.
const MINIMUM_ACTIVE_SECONDS: float = 0.05
const COMBO_LENGTH: int = 3
const HEAVY_MOVES: Array[StringName] = [MeleeMoveset.HEAVY, MeleeMoveset.CHARGED]
const SPEED_KEYS: Dictionary[State, String] = {
	State.CHARGE: "charge",
	State.WINDUP: "windup",
	State.ACTIVE: "active",
	State.RECOVERY: "recovery",
	State.BLOCK: "block",
}

@export var team: StringName = &""

var state: State = State.IDLE
var moveset: MeleeMoveset = MeleeMoveset.tuned(&"unarmed")
## Body part to go for, such as &"legs". Empty means the torso.
var aim_limb: StringName = &""
## Factors on the numbers of the guard, by their key in combat.json. For perks.
var guard_factors: Dictionary[String, float] = {}

var _move: StringName = &""
var _time_left: float = 0.0
var _charged_for: float = 0.0
var _release_wanted: bool = false
var _block_wanted: bool = false
var _combo: int = 0
var _since_light: float = 0.0
var _buffered: StringName = &""
var _buffer_left: float = 0.0
## How long the guard has been up, and how long it was down before that.
var _guard_up: float = 0.0
var _guard_down: float = 0.0
var _hitbox: MeleeHitbox = MeleeHitbox.new()
var _health: HealthComponent = null
var _body: CombatBody = null


static func of(node: Node) -> MeleeAttacker:
	return Components.find(node, KEY) as MeleeAttacker


func _init() -> void:
	add_child(_hitbox)


func _enter_tree() -> void:
	Components.register(self, KEY)


func _ready() -> void:
	_hitbox.landed.connect(_on_landed)
	_health = HealthComponent.of(self)
	if _health != null:
		# In front, so that armour and stagger only see what the guard let through.
		_health.modifiers.push_front(_guard)
		_health.damaged.connect(_on_damaged)
		_health.died.connect(func(_info: DamageInfo) -> void: cancel())
	_body = CombatBody.of(self)
	if _body != null:
		_body.staggered.connect(_on_staggered)
		_body.stagger_ended.connect(_on_stagger_ended)
	CombatBody.add_speed_modifier(Components.entity_of(self), speed_multiplier)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _physics_process(delta: float) -> void:
	_since_light += delta
	_buffer_left -= delta
	if state == State.BLOCK:
		_guard_up += delta
	else:
		_guard_down += delta
	match state:
		State.IDLE, State.BLOCK:
			_rest()
		State.CHARGE:
			_charge(delta)
		State.WINDUP, State.ACTIVE, State.RECOVERY:
			_time_left -= delta
			if _time_left <= 0.0:
				_next_phase()


# --- Orders


func attack_light() -> bool:
	return _order(MeleeMoveset.LIGHT)


## Starts a heavy attack. It strikes when release_heavy is called, harder after a charge.
func begin_heavy() -> bool:
	_release_wanted = false
	return _order(MeleeMoveset.HEAVY)


func release_heavy() -> void:
	_release_wanted = true


func shove() -> bool:
	return _order(MeleeMoveset.SHOVE)


## Holds or drops the guard. A guard asked for during a swing goes up after it.
func set_blocking(wanted: bool) -> void:
	_block_wanted = wanted


## Ends whatever is going on, such as for a dodge.
func cancel() -> void:
	_hitbox.deactivate()
	_buffered = &""
	_combo = 0
	_set_state(State.IDLE)


func is_busy() -> bool:
	return state != State.IDLE and state != State.BLOCK


func is_blocking() -> bool:
	return state == State.BLOCK


## 0 to 1, for the interface and the animation.
func charge_share() -> float:
	if state != State.CHARGE:
		return 0.0
	return clampf(_charged_for / _number("charge_seconds"), 0.0, 1.0)


## Seconds of holding the button until the charge is full.
func charge_seconds() -> float:
	return _number("charge_seconds")


## For the owner's movement.
func speed_multiplier() -> float:
	return _number("speed." + SPEED_KEYS[state]) if SPEED_KEYS.has(state) else 1.0


# --- The course of a move


## Remembers an order given slightly too early, so that quick presses are not lost.
func _order(move: StringName) -> bool:
	if _health != null and _health.is_dead():
		return false
	if is_busy():
		_buffered = move
		_buffer_left = _number("buffer_seconds")
		return false
	return _begin(move)


func _begin(move: StringName) -> bool:
	if move == MeleeMoveset.HEAVY:
		_charged_for = 0.0
		_set_state(State.CHARGE)
		return true
	return _swing(_next_in_combo() if move == MeleeMoveset.LIGHT else move)


func _next_in_combo() -> StringName:
	if _since_light > _number("combo_window_seconds"):
		_combo = 0
	return MeleeMoveset.LIGHT_FINISHER if _combo == COMBO_LENGTH - 1 else MeleeMoveset.LIGHT


func _swing(move: StringName) -> bool:
	var stamina: MeterComponent = MeterComponent.of(self, MeterComponent.STAMINA)
	if stamina != null and not stamina.try_spend(moveset.number(move, "stamina")):
		_set_state(State.IDLE)
		exhausted.emit()
		return false
	_move = move
	if move == MeleeMoveset.LIGHT or move == MeleeMoveset.LIGHT_FINISHER:
		_combo = (_combo + 1) % COMBO_LENGTH
	else:
		_combo = 0
	_time_left = moveset.number(move, "windup_seconds")
	_set_state(State.WINDUP)
	move_started.emit(move)
	Events.combat.attack_started.emit(Components.entity_of(self), move)
	return true


func _charge(delta: float) -> void:
	_charged_for += delta
	if not _release_wanted and _charged_for < _number("charge_limit_seconds"):
		return
	var is_charged: bool = _charged_for >= _number("charge_seconds")
	_swing(MeleeMoveset.CHARGED if is_charged else MeleeMoveset.HEAVY)


func _next_phase() -> void:
	match state:
		State.WINDUP:
			_strike()
		State.ACTIVE:
			_hitbox.deactivate()
			_time_left = moveset.number(_move, "recovery_seconds")
			if _move in HEAVY_MOVES and _hitbox.hits() == 0:
				_time_left *= _number("miss_recovery")
			_set_state(State.RECOVERY)
		State.RECOVERY:
			_since_light = 0.0
			_set_state(State.IDLE)
			_rest()


func _strike() -> void:
	var entity: Node = Components.entity_of(self)
	var info: DamageInfo = moveset.damage_info(_move, entity, team)
	if aim_limb != &"":
		info.meta[CombatDamage.META_AIM_LIMB] = aim_limb
	if _body != null:
		info.amount *= _body.damage_multiplier()
		_body.push(_facing(), moveset.number(_move, "lunge_m"))
	_hitbox.team = team
	var is_shove: bool = _move == MeleeMoveset.SHOVE
	_hitbox.bodies = roundi(99.0 if is_shove else moveset.trait_number("bodies", 99.0))
	_hitbox.carry = 1.0 if is_shove else moveset.trait_number("carry", 1.0)
	_hitbox.set_swing(
		Units.m(moveset.number(_move, "reach_m")), moveset.number(_move, "arc_degrees")
	)
	_hitbox.activate(info)
	_time_left = maxf(moveset.number(_move, "active_seconds"), MINIMUM_ACTIVE_SECONDS)
	_set_state(State.ACTIVE)
	_make_noise(&"noise.combat.swing")
	Services.audio.play_at(_swing_sound(info), global_position, LevelBody.level_of(self))


## A sledgehammer cuts the air slower than a knife.
func _swing_sound(info: DamageInfo) -> StringName:
	if CombatImpact.is_heavy(info):
		return &"sfx.combat.swing_heavy"
	var quick: float = Content.tuning(&"audio").number("cues.quick_seconds")
	if moveset.number(_move, "windup_seconds") <= quick:
		return &"sfx.combat.swing_quick"
	return &"sfx.combat.swing"


## Nothing is under way: carry out a remembered order, or raise or drop the guard.
func _rest() -> void:
	if _buffered != &"" and _buffer_left > 0.0:
		var move: StringName = _buffered
		_buffered = &""
		_begin(move)
		return
	_set_state(State.BLOCK if _block_wanted else State.IDLE)


# --- Reactions


func _on_landed(hurtbox: Hurtbox, info: DamageInfo) -> void:
	var target: Node = Components.entity_of(hurtbox)
	move_landed.emit(target, info)
	_make_noise(&"noise.combat.block" if CombatImpact.was_blocked(info) else &"noise.combat.hit")
	CombatImpact.show(self, target, info, moveset.number(_move, "hit_stop_seconds"))
	if CombatImpact.was_blocked(info):
		return
	if _move == MeleeMoveset.SHOVE:
		CombatTopple.push_over(target as Node2D, info)
	elif info.amount > 0.0:
		var chance: float = moveset.trait_number("bleed_chance", 0.0)
		if chance > 0.0 and Rng.stream(&"combat").randf() < chance:
			WeaponHit.wound(target, CombatWounds.BLEEDING, info.source)


## A light attack is quick enough to go through with. A heavy one is not.
func _on_damaged(info: DamageInfo) -> void:
	var is_heavy: bool = state == State.WINDUP and _move in HEAVY_MOVES
	if state != State.CHARGE and not is_heavy:
		return
	if CombatImpact.was_blocked(info) or info.amount < _number("interrupt_damage"):
		return
	cancel()
	interrupted.emit()


func _guard(info: DamageInfo) -> void:
	var rules: Dictionary = CombatDamage.tuning().table("block")
	if state != State.BLOCK or not String(info.type) in (rules["stops"] as Array):
		return
	if not CombatDamage.is_in_front(_facing(), info.direction, _block_number("arc_degrees")):
		return
	var stamina: MeterComponent = MeterComponent.of(self, MeterComponent.STAMINA)
	if _is_parry(info):
		_parry(info, stamina)
		return
	var cost: float = info.amount * _block_number("stamina_per_damage")
	if stamina != null and not stamina.try_spend(cost):
		stamina.value = 0.0
		guard_broken.emit()
		if _body != null:
			_body.stagger(_block_number("break_stagger_seconds"))
		return
	info.amount *= _block_number("damage_kept")
	info.stagger *= _block_number("stagger_kept")
	info.knockback *= _block_number("knockback_kept")
	info.meta[CombatDamage.META_BLOCKED] = true
	blocked.emit(info)


## Only for a guard raised at the last moment, against somebody within arm's reach. Waving it up
## and down does not count, and nobody parries a charge.
func _is_parry(info: DamageInfo) -> bool:
	if _guard_up > _block_number("parry.seconds") or _guard_down < _block_number("parry.rest"):
		return false
	if info.amount <= 0.0 or info.stagger >= _block_number("parry.stagger_limit"):
		return false
	var source: Node2D = info.source as Node2D if is_instance_valid(info.source) else null
	return (
		source != null
		and (
			source.global_position.distance_to(global_position)
			<= Units.m(_block_number("parry.reach_m"))
		)
	)


func _parry(info: DamageInfo, stamina: MeterComponent) -> void:
	info.amount = 0.0
	info.stagger = 0.0
	info.knockback = 0.0
	info.meta[CombatDamage.META_BLOCKED] = true
	info.meta[CombatDamage.META_PARRIED] = true
	if stamina != null:
		stamina.value += _block_number("parry.stamina")
	var attacker: CombatBody = CombatBody.of(info.source)
	if attacker != null:
		# After the blow has been dealt with, because it would end the attack in the middle of it.
		var points: float = maxf(
			_block_number("parry.stagger"), attacker.poise() * _block_number("parry.poise_share")
		)
		attacker.unbalance.call_deferred(points, _block_number("parry.down"))
	blocked.emit(info)
	parried.emit(info.source)


func _on_staggered(_seconds: float) -> void:
	cancel()
	_set_state(State.STAGGER)


func _on_stagger_ended() -> void:
	if state == State.STAGGER:
		_set_state(State.IDLE)


# --- Helpers


func _facing() -> Vector2:
	return Vector2.from_angle(global_rotation)


func _make_noise(id: StringName) -> void:
	var emitter: NoiseEmitter = NoiseEmitter.of(self)
	if emitter != null:
		emitter.emit_noise(id)


func _number(key: String) -> float:
	return CombatDamage.tuning().number("melee." + key)


func _block_number(key: String) -> float:
	return CombatDamage.tuning().number("block." + key) * (guard_factors.get(key, 1.0) as float)


func _set_state(next: State) -> void:
	if state == next:
		return
	if next == State.BLOCK:
		_guard_up = 0.0
	elif state == State.BLOCK:
		_guard_down = 0.0
	state = next
	state_changed.emit(state)
