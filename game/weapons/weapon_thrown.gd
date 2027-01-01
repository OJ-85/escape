class_name WeaponThrown
extends Node2D
## Something in the air, or on the ground with its fuse burning. Lives for seconds, so it is not
## saved.

const DRAW_ORDER: int = 25
const SPIN: float = 9.0
## How much larger it looks for every metre of height.
const GROWTH: float = 0.12

var def: ThrowableDef = null
var team: StringName = &""

var _flight: WeaponFlight = null
var _thrower: Node = null
var _fuse: float = 0.0
var _picture: Sprite2D = null
var _size: Vector2 = Vector2.ONE


## Throws something from an entity to a place, as far as its range allows. `reach` is a
## factor on that range.
static func launch(
	what: ThrowableDef, thrower: Node2D, to: Vector2, from_team: StringName, reach: float = 1.0
) -> WeaponThrown:
	var world: WorldRoot = WorldRoot.current(thrower.get_tree())
	if world == null:
		return null
	var way: Vector2 = (to - thrower.global_position).limit_length(Units.m(what.range_m * reach))
	var level: Layers.Level = LevelBody.level_of(thrower)
	var from: Vector2 = thrower.global_position
	var thrown: WeaponThrown = WeaponThrown.new()
	thrown.def = what
	thrown.team = from_team
	thrown._thrower = thrower
	thrown._flight = WeaponFlight.plan(thrower, from, level, from + way)
	world.spawn(thrown, from, level)
	Events.combat.attack_started.emit(thrower, &"throw")
	return thrown


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	add_child(NoiseEmitter.new())


func _ready() -> void:
	NoiseEmitter.of(self).team = team
	_flight.near = self
	_picture = Assets.sprite(def.picture)
	_size = _picture.scale * def.picture_scale
	_picture.scale = _size
	_picture.z_index = DRAW_ORDER
	add_child(_picture)


## Only offset the picture. Keep the planned flight and collision origin unchanged.
func show_launch_from(hand: Vector2) -> void:
	_picture.global_position = hand
	create_tween().tween_property(_picture, "position", Vector2.ZERO, .075)


func _physics_process(delta: float) -> void:
	if _flight.has_landed:
		_fuse -= delta
		if _fuse <= 0.0:
			_burst()
		return
	var before: Vector2 = global_position
	_flight.step(delta)
	var struck: bool = _strike(before, _flight.position)
	global_position = _flight.position
	LevelBody.of(self).level = _flight.level
	_picture.scale = _size * (1.0 + GROWTH * maxf(_flight.height_over_floor(), 0.0))
	if def.id == &"throwable.acid_glob":
		_picture.rotation = before.direction_to(_flight.position).angle()
	else:
		_picture.rotation += SPIN * delta
	_fuse = def.fuse_seconds
	if def.bursts_on_contact and (struck or _flight.is_blocked):
		_burst()


## Hits the first body in the way. Glass breaks and does not stop it.
func _strike(from: Vector2, to: Vector2) -> bool:
	if _flight.height_over_floor() > WeaponFlight.BODY_HEIGHT or from == to:
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, to, Layers.bit(Layers.Category.HURTBOX, _flight.level)
	)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	var box: Hurtbox = found.get("collider") as Hurtbox
	if box == null or not box.enabled or (team != &"" and box.team == team):
		return false
	var target: Node = Components.entity_of(box)
	if is_instance_valid(_thrower) and target == _thrower:
		return false
	var health: HealthComponent = HealthComponent.of(target)
	if health != null and health.is_dead():
		return false
	if not def.hit.is_empty():
		_hit(box, found["position"] as Vector2, from.direction_to(to))
	if not target is CharacterBody2D:
		return false
	_flight.position = found["position"]
	_flight.stop()
	return true


func _hit(box: Hurtbox, at: Vector2, direction: Vector2) -> void:
	var info: DamageInfo = DamageInfo.create(
		def.hit["amount"] as float, StringName(def.hit["type"] as String), null, team
	)
	if is_instance_valid(_thrower):
		info.source = _thrower
	info.level = _flight.level
	info.position = at
	info.direction = direction
	info.stagger = def.hit.get("stagger", 0.0) as float
	info.knockback = def.hit.get("knockback_m", 0.0) as float
	if box.receive(info):
		CombatImpact.show(self, Components.entity_of(box), info, 0.0)


func _burst() -> void:
	set_physics_process(false)
	var level: Layers.Level = _flight.level
	# What broke against a wall high above the street burns on the street.
	if not WeaponFlight.has_floor(get_tree(), level, global_position):
		level = Layers.Level.STREET
		LevelBody.of(self).level = level
	if def.sound != &"":
		Services.audio.play_at(def.sound, global_position, level)
	if def.noise != &"":
		NoiseEmitter.of(self).emit_noise(def.noise)
	if def.effect != &"":
		Events.fx.effect_requested.emit(def.effect, global_position, level, {})
	if def.shake > 0.0:
		Events.fx.shake_requested.emit(
			def.shake, WeaponStack.tuning().number("blast.shake_seconds")
		)
	if not def.blast.is_empty():
		var edge: float = WeaponStack.tuning().number("blast.edge_damage")
		var radius_m: float = def.blast["radius_m"] as float
		WeaponBlast.hurt(self, global_position, level, radius_m, def.blast, edge, _thrower)
	if not def.zone.is_empty():
		var zone: WeaponZone = WeaponZone.new(def.zone, _thrower, team)
		WorldRoot.current(get_tree()).spawn(zone, global_position, level)
	queue_free()
