class_name WeaponShooter
extends Node2D
## Fires guns for any entity: finds what is hit, deals the damage and makes the noise. Who holds
## the gun decides when to fire and counts the rounds.

## Once per target and shot, after the damage. `info.amount` is the health really lost.
signal landed(target: Node, info: DamageInfo)

const KEY: StringName = &"weapon_shooter"
## Against endless loops over things that do not stop a shot.
const MOST_THINGS: int = 32
## Mods that make a shot this much less far to hear also change how it sounds.
const MUFFLED_BELOW: float = 0.6

@export var team: StringName = &""

## Factor on all damage of its shots. For perks.
var damage_scale: float = 1.0


static func of(node: Node) -> WeaponShooter:
	return Components.find(node, KEY) as WeaponShooter


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


## Fires one round. Call it in a physics frame. `spread_scale` widens or narrows the spread of
## the gun; `weapon` adds wear and mods, and may be left out for characters without inventory.
## A gun that launches something sends it to `target_at`, or as far as it goes.
func shoot(
	def: WeaponDef,
	direction: Vector2,
	spread_scale: float = 1.0,
	weapon: WeaponStack = null,
	target_at: Vector2 = Vector2.INF
) -> void:
	if def.launches != &"":
		var what: ThrowableDef = ThrowableDef.by_id(def.launches)
		var far: Vector2 = global_position + direction.normalized() * Units.m(what.range_m)
		var goal: Vector2 = target_at if target_at.is_finite() else far
		WeaponThrown.launch(what, Components.entity_of(self) as Node2D, goal, team)
		_announce(def, direction, weapon)
		return
	var rng: RandomNumberGenerator = Rng.stream(&"weapons")
	var spread: float = deg_to_rad(def.spread_degrees) * spread_scale
	var hits: Dictionary[Node, DamageInfo] = {}
	var boxes: Dictionary[Node, Hurtbox] = {}
	for _pellet: int in def.pellets:
		var ray: Vector2 = direction.normalized().rotated(rng.randf_range(-spread, spread))
		_fly(def, ray, hits, boxes)
	var power: float = damage_scale
	if weapon != null:
		power *= weapon.power() * weapon.scale_of(&"damage_scale")
	_announce(def, direction, weapon)
	for target: Node in hits:
		var info: DamageInfo = hits[target]
		info.amount *= power
		if not boxes[target].receive(info):
			continue
		if weapon != null:
			WeaponHit.apply_mods(weapon, target, info)
		CombatImpact.show(self, target, info, def.hit_stop_seconds)
		landed.emit(target, info)


## Follows one pellet and adds what it hits to `hits`. Pellets in one body are one hit.
func _fly(
	def: WeaponDef,
	direction: Vector2,
	hits: Dictionary[Node, DamageInfo],
	boxes: Dictionary[Node, Hurtbox]
) -> void:
	var from: Vector2 = global_position
	var level: Layers.Level = LevelBody.level_of(self)
	var end: Vector2 = from + direction * Units.m(def.range_m)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, end, Layers.mask([Layers.Category.SOLID, Layers.Category.HURTBOX], level)
	)
	query.collide_with_areas = true
	# Somebody may stand so close that the shot begins inside them.
	query.hit_from_inside = true
	var passed: Array[Node] = []
	var ignored: Array[RID] = []
	var stopped: int = 0
	for _step: int in MOST_THINGS:
		query.exclude = ignored
		var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if found.is_empty():
			break
		ignored.append(found["rid"] as RID)
		var thing: Node = found["collider"] as Node
		var at: Vector2 = found["position"]
		var box: Hurtbox = _hurtbox_of(thing)
		var target: Node = Components.entity_of(thing)
		if box != null and target not in passed and _is_foe(box):
			# Glass breaks without stopping a shot.
			if target is CharacterBody2D:
				stopped += 1
			passed.append(target)
			_add_hit(def, target, at, direction, hits)
			boxes[target] = box
			if stopped > def.pierces:
				end = at
				break
		if not thing is Hurtbox:
			end = at
			var back: Dictionary = {
				"direction": found["normal"],
				"gun": def.id,
				"breakable": box != null and hits.has(target)
			}
			Events.fx.effect_requested.emit(&"fx.weapons.wall", at, level, back)
			break
	_leave_round(def, end - direction * 4.0, level)
	var tip := WeaponTracer.barrel(Components.entity_of(self), def.id, from + direction * _muzzle())
	WeaponTracer.trace(self, tip, end, level, def.id)


func _add_hit(
	def: WeaponDef,
	target: Node,
	at: Vector2,
	direction: Vector2,
	hits: Dictionary[Node, DamageInfo]
) -> void:
	if not hits.has(target):
		var info: DamageInfo = DamageInfo.create(
			0.0, def.damage_type, Components.entity_of(self), team
		)
		info.level = LevelBody.level_of(self)
		info.position = at
		info.direction = direction
		info.meta[&"weapon"] = def.id
		hits[target] = info
	hits[target].amount += def.damage_at(Units.to_metres(global_position.distance_to(at)))
	hits[target].stagger += def.stagger
	hits[target].knockback += def.knockback_m


## A door is a solid body with a hurtbox behind its face, so ask the entity as well.
func _hurtbox_of(thing: Node) -> Hurtbox:
	if thing is Hurtbox:
		return thing as Hurtbox
	var entity: Node = Components.entity_of(thing)
	if entity == null:
		return null
	for area: Node in entity.find_children("*", "Area2D", true, false):
		if area is Hurtbox:
			return area as Hurtbox
	return null


func _is_foe(box: Hurtbox) -> bool:
	if not box.enabled or Components.entity_of(box) == Components.entity_of(self):
		return false
	if team != &"" and box.team == team:
		return false
	var health: HealthComponent = HealthComponent.of(box)
	return health == null or not health.is_dead()


func _announce(def: WeaponDef, direction: Vector2, weapon: WeaponStack) -> void:
	var entity: Node = Components.entity_of(self)
	var level: Layers.Level = LevelBody.level_of(self)
	var muzzle: Vector2 = global_position + direction.normalized() * _muzzle()
	var is_muffled: bool = weapon != null and weapon.scale_of(&"noise_scale") < MUFFLED_BELOW
	Services.audio.play_at(&"sfx.weapon.muffled" if is_muffled else def.sound, muzzle, level)
	if def.effect != &"":
		Events.fx.effect_requested.emit(
			def.effect,
			muzzle,
			level,
			{
				"direction": direction,
				"gun": def.id,
				"barrel": WeaponTracer.barrel(entity, def.id, muzzle)
			}
		)
	if def.shake > 0.0 and entity.is_in_group(Groups.PLAYER):
		Events.fx.shake_requested.emit(def.shake, WeaponStack.tuning().number("shake_seconds"))
		Events.fx.kick_requested.emit(-direction, def.shake)
	var emitter: NoiseEmitter = NoiseEmitter.of(self)
	if emitter != null and def.noise != &"":
		# How quietly somebody walks does not make a gun any quieter.
		var before: float = emitter.radius_scale
		emitter.radius_scale = weapon.scale_of(&"noise_scale") if weapon != null else 1.0
		emitter.emit_noise(def.noise)
		emitter.radius_scale = before
	Events.combat.attack_started.emit(entity, &"shoot")


func _leave_round(def: WeaponDef, at: Vector2, level: Layers.Level) -> void:
	if def.recover_chance <= 0.0 or Rng.stream(&"weapons").randf() >= def.recover_chance:
		return
	var world: WorldRoot = WorldRoot.current(get_tree())
	if world != null:
		ItemPickup.spawn(world, ItemStack.create(def.ammo), at, level)


func _muzzle() -> float:
	return Units.m(WeaponStack.tuning().number("muzzle_m"))
