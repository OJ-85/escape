class_name PlayerLook
extends Node
## Moves the player's rig to what the player does: swings, guard, injuries, and what is in
## the hands. How a weapon swings is in its `traits.swings` in content/tuning/combat.json.
## Attached last in the `player` slot, so that everything it listens to exists.

const CLIPS: Dictionary[StringName, StringName] = {
	MeleeMoveset.LIGHT: &"attack_light",
	MeleeMoveset.LIGHT_FINISHER: &"attack_light",
	MeleeMoveset.HEAVY: &"attack_heavy",
	MeleeMoveset.CHARGED: &"attack_heavy",
	MeleeMoveset.SHOVE: &"shove",
}
const RIGHT: StringName = &"hand_r"
const LEFT: StringName = &"hand_l"
const INTERRUPTED_SECONDS: float = 0.35

var _player: Node2D = null
var _rig: ArtRig = null
var _melee: MeleeAttacker = null
var _torch: TorchLight = null
var _armed: bool = false
var _close_weapon: bool = false
var _swing: StringName = &""
var _landed: bool = false
var _trail: Line2D
var _tip: float = 0.0
var _age: float = 0.0
var _samples: Array[Vector2] = []
var _times: Array[float] = []
var _was_charging: bool = false
var _controller: PlayerController
var _health: HealthComponent
var _travel := Vector2.ZERO
var _turn_window: float = 0.0
var _roll := Vector2.ZERO
var _breath: float = 0.0
var _tuning: TuningTable = Content.tuning(&"player")


func _ready() -> void:
	_player = Components.entity_of(self) as Node2D
	_rig = _player.get_node("Visual") as ArtRig
	# Raise only the figure over equipment. Combat controls the rig order and the shadow stays low.
	var figure := _rig.socket(&"head").get_parent() as CanvasItem
	figure.z_index = 1
	_melee = MeleeAttacker.of(_player)
	_melee.move_started.connect(_on_move_started)
	_melee.state_changed.connect(_on_state_changed)
	_melee.move_landed.connect(func(_target: Node, _info: DamageInfo) -> void: _landed = true)
	_melee.blocked.connect(_on_blocked)
	_melee.parried.connect(func(_attacker: Node) -> void: _rig.play(&"parry"))
	_make_trail()
	_melee.interrupted.connect(func() -> void: _rig.play(&"stagger", INTERRUPTED_SECONDS))
	_controller = _player as PlayerController
	if _controller != null:
		_controller.dodged.connect(_on_dodged)
	_health = HealthComponent.of(_player)
	_health.damaged.connect(func(info: DamageInfo) -> void: _rig.flinch(info.direction))
	_health.died.connect(func(_info: DamageInfo) -> void: _rig.play(&"dead"))
	Events.player.respawned.connect(func(_who: Node2D) -> void: _rig.release())
	CombatBody.of(_player).staggered.connect(
		func(for_seconds: float) -> void: _rig.play(&"stagger", for_seconds)
	)
	_torch = TorchLight.of(_player)
	if _torch != null:
		_torch.switched.connect(_show_torch)
		_show_torch(_torch.enabled)
	Events.items.equipped.connect(_on_equipped)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	if inventory != null:
		_show_held(inventory.held())


func _on_dodged(direction: Vector2) -> void:
	_travel = Vector2.ZERO
	_roll = direction
	_rig.play(&"dodge", _tuning.number("dodge.seconds"))


## Measure a reversal across the short pause as velocity crosses zero.
func _turn(velocity: Vector2, delta: float) -> void:
	_turn_window = maxf(0.0, _turn_window - delta)
	if _turn_window == 0.0:
		_travel = Vector2.ZERO
	if velocity.length() < Units.m(_tuning.number("walk.speed_mps")):
		return
	if _travel != Vector2.ZERO and absf(_travel.angle_to(velocity)) > deg_to_rad(100.0):
		_rig.play(&"turn_fast")
	_travel = velocity
	_turn_window = .25


func _posture(delta: float, stance: StringName) -> StringName:
	var target: float = 0.0
	if _controller.motor.gait == PlayerMotor.Gait.DODGE and _roll != Vector2.ZERO:
		target = angle_difference(_player.global_rotation, _roll.angle())
	else:
		_roll = Vector2.ZERO
		if _controller.has_control() and not _melee.is_busy():
			var velocity := _controller.get_real_velocity()
			_turn(velocity, delta)
			if velocity.is_zero_approx() and stance == &"":
				var hurt := _health.health < _health.max_health * .35
				if hurt or _controller.stamina.exhausted:
					# Brace a hand low. A wound favours one side, exhaustion rocks with breath.
					stance = &"crouch"
					_breath = fposmod(_breath + delta / 1.6, 1.0)
					target = .18 if hurt else .085 * sin(TAU * _breath)
		else:
			_travel = Vector2.ZERO
	if _melee.charge_share() >= 1.0:
		target += .022 * sin(TAU * 7.5 * _age)
	# Keep the motor's aim and collision transform independent of a backward roll.
	_rig.rotation = rotate_toward(_rig.rotation, target, delta * TAU * 4.0)
	return stance


func _process(delta: float) -> void:
	var stance: StringName = &""
	if _melee.is_blocking():
		stance = &"block"
	elif Input.is_action_pressed(&"crouch"):
		stance = &"crouch"
	elif _close_weapon:
		stance = &"guard"
	elif _armed or _torch != null and _torch.enabled:
		stance = &"aim"
	_rig.set_stance(_posture(delta, stance) if _controller != null else stance)
	_trace(delta)


func _on_blocked(info: DamageInfo) -> void:
	if not info.meta.has(CombatDamage.META_PARRIED):
		_rig.play(&"block_hit")


func _make_trail() -> void:
	_trail = Line2D.new()
	_trail.name = "SwingTrail"
	_trail.width = Units.m(.065)
	_trail.default_color = Color(.91, .8, .57, .26)
	_trail.width_curve = Curve.new()
	_trail.width_curve.add_point(Vector2.ZERO)
	_trail.width_curve.add_point(Vector2.ONE)
	_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_trail.z_index = 2
	_rig.add_child(_trail)


func _trace(delta: float) -> void:
	_age += delta
	if not _close_weapon or _health.is_dead() or _swing == MeleeMoveset.SHOVE:
		_clear_trail()
		return
	var moving := _melee.state in [MeleeAttacker.State.WINDUP, MeleeAttacker.State.ACTIVE]
	if not moving and _samples.is_empty():
		return
	# Age in seconds so the visible arc has the same length at different frame rates.
	while not _times.is_empty() and _age - _times.front() > .068:
		_samples.pop_front()
		_times.pop_front()
	if moving:
		var hand := _rig.socket(RIGHT)
		var point := hand.to_global(Vector2.RIGHT * _tip)
		if _samples.is_empty() or point.distance_to(_samples.back()) > Units.m(.018):
			_samples.append(point)
			_times.append(_age)
	# A fast backhand can sweep round the whole body in the same interval.
	var remaining := Units.m(.58) * _rig.global_scale.abs().x
	for i: int in range(_samples.size() - 2, -1, -1):
		var length := _samples[i + 1].distance_to(_samples[i])
		if length > remaining:
			_samples[i] = _samples[i + 1].move_toward(_samples[i], remaining)
			_samples = _samples.slice(i)
			_times = _times.slice(i)
			break
		remaining -= length
	_trail.clear_points()
	for sample: Vector2 in _samples:
		_trail.add_point(_trail.to_local(sample))


func _clear_trail() -> void:
	if _samples.is_empty():
		return
	_samples.clear()
	_times.clear()
	_trail.clear_points()


func _on_state_changed(state: MeleeAttacker.State) -> void:
	if state == MeleeAttacker.State.CHARGE:
		_rig.draw_back(_clip_of(MeleeMoveset.HEAVY), _melee.charge_seconds())
	elif _was_charging and state != MeleeAttacker.State.WINDUP:
		_rig.lower_swing()
	if (
		state == MeleeAttacker.State.RECOVERY
		and _swing in MeleeAttacker.HEAVY_MOVES
		and not _landed
	):
		var recovery := _melee.moveset.number(_swing, "recovery_seconds")
		_rig.play(&"miss_recover", recovery * CombatDamage.tuning().number("melee.miss_recovery"))
	if state in [MeleeAttacker.State.STAGGER, MeleeAttacker.State.IDLE]:
		_clear_trail()
		_swing = &""
	_was_charging = state == MeleeAttacker.State.CHARGE


func _clip_of(move: StringName) -> StringName:
	var swings: Dictionary = _melee.moveset.traits.get("swings", {})
	var family: String = "heavy" if move == MeleeMoveset.CHARGED else String(move)
	return StringName(swings.get(family, String(CLIPS[move])) as String)


func _on_move_started(move: StringName) -> void:
	_swing = move
	_landed = false
	_clear_trail()
	var moves: MeleeMoveset = _melee.moveset
	_rig.swing(_clip_of(move), moves.number(move, "windup_seconds"), moves.seconds_after_blow(move))


func _on_equipped(entity: Node, slot: StringName, stack: ItemStack) -> void:
	if entity == _player and slot == InventoryComponent.HAND:
		var had_weapon := _close_weapon
		_show_held(stack)
		if (
			_controller != null
			and _controller.has_control()
			and _controller.motor.gait != PlayerMotor.Gait.DODGE
			and not _melee.is_busy()
			and not _health.is_dead()
		):
			if _close_weapon and not had_weapon:
				_rig.play(&"draw")
			elif had_weapon and not _armed:
				_rig.play(&"stow")


## Weapons have a picture of their own. Smaller things stay out of sight in the fist.
func _show_held(stack: ItemStack) -> void:
	var sprite: StringName = &""
	if stack != null:
		sprite = StringName(String(stack.item_id).replace("item.", "sprite.weapons."))
	_armed = sprite != &"" and Assets.has(sprite)
	var weapon := WeaponDef.of(stack)
	_close_weapon = _armed and weapon != null and weapon.kind == WeaponDef.MELEE
	_clear_trail()
	if _close_weapon:
		_tip = (Assets.texture(sprite).get_width() - Assets.pivot(sprite).x) * Units.ART_SCALE
	_rig.hold(RIGHT, sprite if _armed else &"")


func _show_torch(is_on: bool) -> void:
	_rig.hold(LEFT, &"sprite.weapons.torch" if is_on else &"")
