class_name WeaponHands
extends Node2D
## The weapon or throwable in the player's hand: aims, fires, reloads and throws, wears every
## weapon with use and brings in its mods. In the `player` slot. Unaimed, a gun is a club.

## Anything the display shows has changed.
signal changed
signal fired
signal reloaded
signal jammed

const KEY: StringName = &"weapon_hands"

## The weapon in the hand, or null.
var weapon: WeaponStack = null
## What flies in an arc from the hand or the gun in it, or null.
var throwable: ThrowableDef = null
## Where that would land, while aiming. Null for guns that shoot straight.
var preview: WeaponFlight = null
var is_aiming: bool = false
var is_jammed: bool = false

var _motion: WeaponMotion
var _cooldown: float = 0.0
var _trigger_buffer: float = 0.0
var _reload_left: float = 0.0
## 0 for a calm aim, 1 for a hasty one.
var _unrest: float = 1.0
var _light: WorldLight = null
var _shooter: WeaponShooter = WeaponShooter.new()

@onready var _player: Node2D = Components.entity_of(self) as Node2D
@onready var _inventory: InventoryComponent = InventoryComponent.of(self)
@onready var _melee: MeleeAttacker = MeleeAttacker.of(self)
@onready var _melee_input: MeleePlayerInput = MeleePlayerInput.of(self)


static func of(node: Node) -> WeaponHands:
	return Components.find(node, KEY) as WeaponHands


func _init() -> void:
	# Ahead of the melee input, so that raising a gun never raises the guard first.
	process_physics_priority = -1
	_shooter.team = &"player"
	add_child(_shooter)


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	_motion = WeaponMotion.new(self, _player)
	add_child(_motion)
	add_child(WeaponAimView.new(self))
	CombatBody.add_speed_modifier(_player, speed_multiplier)
	_melee.move_started.connect(_on_move_started)
	_melee.move_landed.connect(_on_move_landed)
	CombatBody.of(self).staggered.connect(func(_seconds: float) -> void: _cancel_reload())
	Events.items.equipped.connect(_on_equipped)
	_take(_inventory.held())


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_trigger_buffer = maxf(_trigger_buffer - delta, 0.0)
	var able: bool = _is_able()
	_set_aiming(able and (_has_gun() or throwable != null) and Input.is_action_pressed(&"block"))
	_unrest = move_toward(_unrest, 0.0, delta / _number("aim.settle_seconds"))
	preview = _plan() if is_aiming and throwable != null else null
	if not able or not (_has_gun() or throwable != null):
		_cancel_reload()
		return
	if is_aiming and Input.is_action_just_pressed(&"attack_light"):
		_trigger_buffer = _number("aim.buffer_seconds")
	if _trigger_buffer > 0.0 and _cooldown <= 0.0:
		_trigger_buffer = 0.0
		if _has_gun():
			pull_trigger()
		else:
			throw()
	if _wants_reload():
		reload()
	_advance_reload(delta)


## Fires, or finds out why not. Returns whether a shot was fired.
func pull_trigger() -> bool:
	if is_jammed or weapon.is_broken():
		_click(&"weapons.broken" if weapon.is_broken() else &"weapons.jammed")
		return false
	if weapon.loaded() <= 0:
		_click(&"")
		reload()
		return false
	_cancel_reload()
	if Rng.stream(&"weapons").randf() < weapon.jam_chance():
		is_jammed = true
		_click(&"weapons.jammed")
		jammed.emit()
		return false
	weapon.set_loaded(weapon.loaded() - 1)
	var direction: Vector2 = Vector2.from_angle(global_rotation)
	_shooter.shoot(weapon.def, direction, spread_scale(), weapon, aim_point())
	_cooldown = weapon.def.fire_seconds
	_unrest = minf(_unrest + weapon.def.recoil, 1.0)
	_wear(1.0)
	fired.emit()
	changed.emit()
	return true


## Throws one of what is in the hand to where the player aims.
func throw() -> void:
	var what: ThrowableDef = throwable
	var target: Vector2 = aim_point()
	_cooldown = _number("throw.seconds")
	Services.audio.play_at(&"sfx.weapon.throw", global_position, LevelBody.level_of(self))
	var launched := WeaponThrown.launch(
		what, _player, target, _shooter.team, _number("throw.reach")
	)
	_motion.release_item(launched)
	_inventory.hotbar.take(_inventory.selected, 1)


## The place the player points at, within the range of what is thrown. A stick sets the distance
## by how far it is tilted.
func aim_point() -> Vector2:
	var reach: float = Units.m(
		throwable.range_m * _number("throw.reach") if throwable != null else 0.0
	)
	var nearest: float = Units.m(_number("throw.nearest_m"))
	var aim: PlayerAim = _player.get_node_or_null(^"Aim") as PlayerAim
	if aim != null and aim.mouse_used_last:
		var offset: Vector2 = get_global_mouse_position() - global_position
		return global_position + offset.normalized() * clampf(offset.length(), nearest, reach)
	var tilt: float = aim.reach().length() if aim != null else 0.0
	if tilt == 0.0:
		tilt = _number("throw.untilted_share")
	var facing: Vector2 = Vector2.from_angle(global_rotation)
	return global_position + facing * clampf(reach * tilt, nearest, reach)


## Starts to reload, or to clear a jam. Returns false when there is no reason or no ammunition.
func reload() -> bool:
	if is_reloading() or not _has_gun():
		return false
	if is_jammed:
		_start_reload(_number("wear.clear_jam_seconds"))
		return true
	if weapon.loaded() >= weapon.magazine():
		return false
	if reserve() <= 0:
		Events.ui.toast_requested.emit(&"weapons.no_ammo", {"item": _name_of(weapon.def.ammo)})
		return false
	_start_reload(weapon.def.reload_seconds)
	return true


func is_reloading() -> bool:
	return _reload_left > 0.0


## Rounds carried for the gun in the hand.
func reserve() -> int:
	return _inventory.count_of(weapon.def.ammo) if _has_gun() else 0


## Factor on the spread of the gun: wide just after aiming, a shot or while moving.
func spread_scale() -> float:
	var body: CharacterBody2D = _player as CharacterBody2D
	var pace: float = clampf(body.velocity.length() / Units.m(_number("aim.moving_mps")), 0.0, 1.0)
	var unrest: float = maxf(_unrest, pace * _number("aim.moving_unrest"))
	return lerpf(1.0, _number("aim.hasty_spread"), unrest) * weapon.scale_of(&"spread_scale")


func speed_multiplier() -> float:
	if is_aiming:
		return _number("aim.speed")
	return _number("aim.reload_speed") if is_reloading() else 1.0


## Call after changing the weapon in the hand from outside, such as on a workbench.
func refresh() -> void:
	if weapon != null:
		_melee.moveset.extra["stamina"] = weapon.scale_of(&"stamina_scale")
		_melee.moveset.extra["stagger"] = weapon.scale_of(&"stagger_scale")
	_show_light()
	changed.emit()


# --- Orders


func _is_able() -> bool:
	if _player.has_method(&"has_control") and not (_player.call(&"has_control") as bool):
		return false
	return not CombatBody.of(self).is_staggered()


func _has_gun() -> bool:
	return weapon != null and weapon.def.is_gun()


func _plan() -> WeaponFlight:
	var level: Layers.Level = LevelBody.level_of(self)
	var flight: WeaponFlight = WeaponFlight.plan(_player, global_position, level, aim_point())
	flight.finish()
	return flight


func _set_aiming(wanted: bool) -> void:
	# A swing that has begun is finished first.
	if wanted and not is_aiming and _melee.is_busy():
		return
	if wanted == is_aiming:
		return
	is_aiming = wanted
	_unrest = 1.0
	_melee_input.enabled = not wanted


## A gamepad has one button for reloading and using things. Things come first.
func _wants_reload() -> bool:
	if not Input.is_action_just_pressed(&"reload"):
		return false
	var interactor: Interactor = Interactor.of(self)
	var is_using: bool = interactor != null and is_instance_valid(interactor.target)
	return not (is_using and Input.is_action_just_pressed(&"interact"))


func _click(toast: StringName) -> void:
	_cooldown = _number("dry_seconds")
	Services.audio.play_at(&"sfx.weapon.dry", global_position, LevelBody.level_of(self))
	if toast != &"":
		var words: Dictionary = {
			"item": _name_of(weapon.stack.item_id), "button": UiGlyph.name_of(&"reload")
		}
		Events.ui.toast_requested.emit(toast, words)


# --- Reloading


func _start_reload(for_seconds: float) -> void:
	_reload_left = for_seconds
	var own: String = "sfx.weapon.reload_%s" % String(weapon.def.id).get_slice(".", 1)
	var sound: StringName = StringName(own) if Assets.has(StringName(own)) else &"sfx.weapon.reload"
	_motion.load_round(for_seconds, sound)
	changed.emit()


func _cancel_reload() -> void:
	if is_reloading():
		_reload_left = 0.0
		_motion.finish_loading()
		changed.emit()


func _advance_reload(delta: float) -> void:
	if not is_reloading():
		return
	_reload_left -= delta
	_motion.sync_sound(_reload_left)
	if _reload_left > 0.0:
		return
	_reload_left = 0.0
	_motion.finish_loading()
	if is_jammed:
		is_jammed = false
		changed.emit()
		return
	var wanted: int = 1 if weapon.def.reload_single else weapon.magazine() - weapon.loaded()
	var rounds: int = mini(wanted, reserve())
	if rounds > 0 and _inventory.spend(weapon.def.ammo, rounds):
		weapon.set_loaded(weapon.loaded() + rounds)
	reloaded.emit()
	changed.emit()
	if weapon.def.reload_single and weapon.loaded() < weapon.magazine() and reserve() > 0:
		_start_reload(weapon.def.reload_seconds)


# --- What is in the hand


func _on_equipped(entity: Node, slot: StringName, stack: ItemStack) -> void:
	if entity == _player and slot == InventoryComponent.HAND:
		_take(stack)


func _take(stack: ItemStack) -> void:
	_reload_left = 0.0
	is_jammed = false
	_trigger_buffer = 0.0
	weapon = WeaponStack.of(stack)
	throwable = ThrowableDef.of(stack)
	preview = null
	if _has_gun() and weapon.def.launches != &"":
		throwable = ThrowableDef.by_id(weapon.def.launches)
	_motion.equip()
	refresh()


func _on_move_started(_move: StringName) -> void:
	if weapon != null:
		_melee.moveset.damage_scale = (
			weapon.power() * weapon.scale_of(&"damage_scale") * weapon.def.melee_damage
		)


func _on_move_landed(target: Node, info: DamageInfo) -> void:
	if weapon == null or info.meta.get(CombatDamage.META_MOVE) == MeleeMoveset.SHOVE:
		return
	WeaponHit.apply_mods(weapon, target, info)
	_wear(1.0)


func _wear(uses: float) -> void:
	if weapon.wear(uses * _number("wear.per_use")):
		Events.ui.toast_requested.emit(&"weapons.broke", {"item": _name_of(weapon.stack.item_id)})
	changed.emit()


## The first mod with a light decides. Two lights at one place would only add up.
func _show_light() -> void:
	if _light != null:
		_light.queue_free()
		_light = null
	if weapon == null:
		return
	for mod: WeaponModDef in weapon.mods():
		if mod != null and not mod.light.is_empty():
			_light = WorldLight.new()
			_light.radius_m = mod.light["radius_m"] as float
			_light.brightness = mod.light["brightness"] as float
			_light.uv = mod.light.get("uv", 0.0) as float
			_light.color = Color.html(mod.light["colour"] as String)
			_light.carrier = _player
			_light.carrier_exposure = mod.light["exposure"] as float
			_light.position.x = Units.m(_number("muzzle_m"))
			add_child(_light)
			return


func _name_of(item_id: StringName) -> String:
	return Localization.text((Content.items.get_def(item_id) as ItemDef).name_key)


func _number(key: String) -> float:
	return WeaponStack.tuning().number(key)
