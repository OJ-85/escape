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
	# Keep the motor's aim and collision transform independent of a backward roll.
	_rig.rotation = rotate_toward(_rig.rotation, target, delta * TAU * 4.0)
	return stance


func _process(delta: float) -> void:
	var stance: StringName = &""
	if _melee.is_blocking():
		stance = &"block"
	elif Input.is_action_pressed(&"crouch"):
		stance = &"crouch"
	elif _armed or _torch != null and _torch.enabled:
		stance = &"aim"
	_rig.set_stance(_posture(delta, stance) if _controller != null else stance)


func _on_state_changed(state: MeleeAttacker.State) -> void:
	if state == MeleeAttacker.State.CHARGE:
		_rig.draw_back(_clip_of(MeleeMoveset.HEAVY), _melee.charge_seconds())
	elif _was_charging and state != MeleeAttacker.State.WINDUP:
		_rig.lower_swing()
	_was_charging = state == MeleeAttacker.State.CHARGE


func _clip_of(move: StringName) -> StringName:
	var swings: Dictionary = _melee.moveset.traits.get("swings", {})
	var family: String = "heavy" if move == MeleeMoveset.CHARGED else String(move)
	return StringName(swings.get(family, String(CLIPS[move])) as String)


func _on_move_started(move: StringName) -> void:
	var moves: MeleeMoveset = _melee.moveset
	_rig.swing(_clip_of(move), moves.number(move, "windup_seconds"), moves.seconds_after_blow(move))


func _on_equipped(entity: Node, slot: StringName, stack: ItemStack) -> void:
	if entity == _player and slot == InventoryComponent.HAND:
		_show_held(stack)


## Weapons have a picture of their own. Smaller things stay out of sight in the fist.
func _show_held(stack: ItemStack) -> void:
	var sprite: StringName = &""
	if stack != null:
		sprite = StringName(String(stack.item_id).replace("item.", "sprite.weapons."))
	_armed = sprite != &"" and Assets.has(sprite)
	_rig.hold(RIGHT, sprite if _armed else &"")


func _show_torch(is_on: bool) -> void:
	_rig.hold(LEFT, &"sprite.weapons.torch" if is_on else &"")
