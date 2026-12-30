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


func _ready() -> void:
	_player = Components.entity_of(self) as Node2D
	_rig = _player.get_node("Visual") as ArtRig
	_melee = MeleeAttacker.of(_player)
	_melee.move_started.connect(_on_move_started)
	_melee.state_changed.connect(_on_state_changed)
	_melee.interrupted.connect(func() -> void: _rig.play(&"stagger", INTERRUPTED_SECONDS))
	var health: HealthComponent = HealthComponent.of(_player)
	health.damaged.connect(func(info: DamageInfo) -> void: _rig.flinch(info.direction))
	health.died.connect(func(_info: DamageInfo) -> void: _rig.play(&"dead"))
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


func _process(_delta: float) -> void:
	var stance: StringName = &""
	if _melee.is_blocking():
		stance = &"block"
	elif Input.is_action_pressed(&"crouch"):
		stance = &"crouch"
	elif _armed or _torch != null and _torch.enabled:
		stance = &"aim"
	_rig.set_stance(stance)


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
