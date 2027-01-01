class_name ArtEffects
extends Node
## Shows the effects that other features ask for with Events.fx.effect_requested, and keeps
## the blood and scorch marks on the ground. One per world, from the `world_systems` slot.

const POOL: StringName = &"fx.blood_pool"
## Marks lie above the ground and below everything that stands on it.
const DECAL_Z: int = -40
const PARTICLE_Z: int = 30

## Effects that were asked for but do not exist yet. Shown by the `effects` command.
var missing: Dictionary[StringName, bool] = {}

var _tuning: TuningTable = Content.tuning(&"art")
var _decals: Array[Sprite2D] = []
var _bursts: int = 0
## Looks only, so it stays out of the run's own randomness.
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _glow: CanvasItemMaterial = CanvasItemMaterial.new()


func _ready() -> void:
	_random.seed = 1
	_glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	Events.fx.effect_requested.connect(show_effect)
	Events.combat.entity_died.connect(_on_entity_died)


## `params` may hold a `direction` and a `scale`.
func show_effect(id: StringName, at: Vector2, level: Layers.Level, params: Dictionary = {}) -> void:
	var world: WorldRoot = WorldRoot.current(get_tree())
	if world == null:
		return
	if not Content.registry(&"effects").has(id):
		missing[id] = true
		return
	var def: ArtEffectDef = Content.registry(&"effects").get_def(id) as ArtEffectDef
	var host: Node2D = world.level_container(level)
	var direction: Vector2 = params.get("direction", Vector2.ZERO)
	# CombatFeedback already placed the parry at the weapon hand.
	if params.get("parried", false):
		return
	var barrel: Vector2 = params.get("barrel", at)
	var gun: StringName = params.get("gun", &"")
	if id in [&"fx.weapons.muzzle", &"fx.weapons.muzzle_big"] and gun != &"":
		if _bursts < _tuning.integer("effects.burst_limit"):
			var shot := ShotPicture.new(gun, direction, level)
			shot.position = barrel
			_track(host, shot)
	if id == &"fx.weapons.wall" and gun != &"":
		# A door receives its own contact from CombatImpact and can swing away.
		if params.get("breakable", false):
			return
		_hole(host, at, level, direction, gun)
	var surface := ImpactCast.pick(get_tree(), id, at, level, params)
	var struck := params.get("target") as Node2D
	if is_instance_valid(struck):
		var body := CombatBody.of(struck)
		if body != null and body.is_staggered():
			_contact(host, struck.global_position, level, &"stagger", direction)
	if not surface.is_empty():
		var bleeds := surface in [&"flesh", &"bone"]
		if bleeds and params.get("harmless", false):
			return
		if bleeds and direction.is_zero_approx():
			# One bearing for both the falling bead and the wet mark.
			direction = Vector2.from_angle(_random.randf() * TAU)
		_contact(host, at, level, surface, direction)
		if not bleeds and surface not in [&"parry", &"block"]:
			return
	for burst: Dictionary in def.bursts:
		_add_burst(burst, host, barrel, level, direction)
	if not def.decal.is_empty():
		_add_decal(
			def.decal,
			host,
			at,
			level,
			direction,
			params.get("scale", 1.0) as float,
			id == &"fx.combat.hit"
		)
	if not def.flash.is_empty():
		_add_flash(def.flash, host, at, level)


func _contact(
	host: Node2D, at: Vector2, level: Layers.Level, surface: StringName, direction: Vector2
) -> void:
	if _bursts >= _tuning.integer("effects.burst_limit"):
		return
	var strip := ImpactFrames.new(surface, direction, level)
	strip.position = at
	_track(host, strip)


func _track(host: Node2D, strip: Node2D) -> void:
	_bursts += 1
	strip.tree_exited.connect(func() -> void: _bursts -= 1)
	host.add_child(strip)


func _hole(
	host: Node2D, at: Vector2, level: Layers.Level, normal: Vector2, gun: StringName
) -> void:
	var size := 5.
	match gun:
		&"weapon.rifle":
			size = 6.5
		&"weapon.shotgun":
			size = 3.6
		&"weapon.crossbow":
			size = 4.
	var spot := Assets.sprite(&"sprite.fx.particle_chip")
	spot.position = at - normal * 0.8
	spot.rotation = normal.angle()
	spot.self_modulate = Color("211914")
	spot.light_mask = Layers.light_bit(level)
	spot.z_index = 1
	spot.scale = (
		Vector2(0.62 if gun == &"weapon.crossbow" else 1., 1.) * size / spot.texture.get_width()
	)
	var lip := Assets.sprite(&"sprite.fx.particle_chip")
	lip.scale = Vector2.ONE * 1.35
	lip.show_behind_parent = true
	lip.self_modulate = Color("a59880")
	lip.light_mask = spot.light_mask
	spot.add_child(lip)
	host.add_child(spot)
	_keep(spot)


func decal_count() -> int:
	return _decals.size()


func clear_decals() -> void:
	for decal: Sprite2D in _decals:
		if is_instance_valid(decal):
			decal.queue_free()
	_decals.clear()


func _add_burst(
	data: Dictionary, host: Node2D, at: Vector2, level: Layers.Level, direction: Vector2
) -> void:
	if _bursts >= _tuning.integer("effects.burst_limit"):
		return
	var texture: Texture2D = Assets.texture(StringName(data["sprite"] as String))
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.texture = texture
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = data["count"] as int
	particles.lifetime = data["seconds"] as float
	particles.lifetime_randomness = 0.5
	particles.use_fixed_seed = true
	particles.seed = _random.randi()
	particles.gravity = Vector2.ZERO
	# Without a direction the burst goes all round.
	particles.direction = direction if direction != Vector2.ZERO else Vector2.RIGHT
	particles.spread = (
		data.get("spread_degrees", 180.0) as float if direction != Vector2.ZERO else 180.0
	)
	var speed: Array = data["speed_mps"]
	particles.initial_velocity_min = Units.m(speed[0] as float)
	particles.initial_velocity_max = Units.m(speed[1] as float)
	var damping: float = Units.m(data.get("damping_mps2", 0.0) as float)
	particles.damping_min = damping
	particles.damping_max = damping
	var size: float = Units.m(data["size_m"] as float) / texture.get_height()
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size * 1.3
	particles.scale_amount_curve = _line(1.0, data.get("grow", 1.0) as float)
	particles.color_ramp = _fading(
		Color(Color.html(data["colour"] as String), data.get("opacity", 1.0) as float)
	)
	particles.particle_flag_align_y = data.get("aligned", false)
	if data.get("glows", false):
		particles.material = _glow
		particles.modulate.a = AccessFlash.amount()
	particles.light_mask = Layers.light_bit(level)
	particles.z_index = PARTICLE_Z
	particles.position = at
	_bursts += 1
	particles.tree_exited.connect(func() -> void: _bursts -= 1)
	particles.finished.connect(particles.queue_free)
	host.add_child(particles)
	particles.emitting = true


func _add_decal(
	data: Dictionary,
	host: Node2D,
	at: Vector2,
	level: Layers.Level,
	direction: Vector2,
	factor: float,
	landing: bool
) -> void:
	var sprites: Array = data["sprites"]
	var picked: String = sprites[_random.randi() % sprites.size()]
	var decal: Sprite2D = Assets.sprite(StringName(picked))
	var size: Array = data["scale"]
	var angle: float = direction.angle() if direction != Vector2.ZERO else _random.randf() * TAU
	var full: Vector2 = (
		decal.scale * _random.randf_range(size[0] as float, size[1] as float) * factor
	)
	decal.rotation = angle
	decal.flip_v = _random.randf() < 0.5
	decal.position = at + Vector2.from_angle(angle) * Units.m(data.get("offset_m", 0.0) as float)
	decal.z_index = DECAL_Z
	decal.light_mask = Layers.light_bit(level)
	decal.scale = full
	host.add_child(decal)
	_keep(decal)
	if landing:
		decal.hide()
		decal.create_tween().tween_interval(ImpactFrames.LAND).finished.connect(decal.show)
	var grow: float = data.get("grow_seconds", 0.0)
	if grow > 0.0:
		decal.scale = full * 0.2
		var tween: Tween = decal.create_tween()
		tween.tween_property(decal, ^"scale", full, grow).set_ease(Tween.EASE_OUT).set_trans(
			Tween.TRANS_QUAD
		)


func _keep(decal: Sprite2D) -> void:
	_decals.append(decal)
	if _decals.size() > _tuning.integer("effects.decal_limit"):
		_fade(_decals.pop_front())


func _fade(decal: Sprite2D) -> void:
	if not is_instance_valid(decal):
		return
	var tween: Tween = decal.create_tween()
	tween.tween_property(decal, ^"modulate:a", 0.0, _tuning.number("effects.decal_fade_seconds"))
	tween.tween_callback(decal.queue_free)


func _add_flash(data: Dictionary, host: Node2D, at: Vector2, level: Layers.Level) -> void:
	var light: PointLight2D = PointLight2D.new()
	light.texture = Assets.texture(&"sprite.fx.light_round")
	light.texture_scale = Units.m(data["radius_m"] as float) * 2.0 / light.texture.get_width()
	light.color = Color.html(data["colour"] as String)
	light.energy = data["energy"] as float * AccessFlash.amount()
	light.range_item_cull_mask = Layers.light_bit(level)
	light.range_z_min = -4096
	light.range_z_max = 4096
	light.position = at
	# At 0 it would graze flat ground and light nothing.
	light.height = WorldLight.HEIGHT
	if data.get("casts_shadow", false) as bool:
		light.shadow_enabled = true
		# Whatever it lights can be seen, for as long as it lasts.
		light.add_to_group(Groups.LIGHT_SOURCE)
	light.shadow_item_cull_mask = Layers.light_bit(level)
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	host.add_child(light)
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses != null and light.is_in_group(Groups.LIGHT_SOURCE):
		senses.flash(at, Units.m(data["radius_m"] as float))
	var tween: Tween = light.create_tween()
	# Full for a moment, so that the eye catches what it shows.
	tween.tween_interval(data["seconds"] as float * 0.35)
	tween.tween_property(light, ^"energy", 0.0, data["seconds"] as float * 0.65)
	tween.tween_callback(light.queue_free)


func _on_entity_died(entity: Node, _info: DamageInfo) -> void:
	var bleeds: bool = false
	for group: StringName in [Groups.PLAYER, Groups.INFECTED, Groups.HUMAN]:
		bleeds = bleeds or entity.is_in_group(group)
	if bleeds and entity is Node2D:
		show_effect(POOL, (entity as Node2D).global_position, LevelBody.level_of(entity))


func _line(from: float, to: float) -> Curve:
	var curve: Curve = Curve.new()
	curve.max_value = maxf(from, maxf(to, 1.0))
	curve.add_point(Vector2(0.0, from))
	curve.add_point(Vector2(1.0, to))
	return curve


func _fading(colour: Color) -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = [0.0, 0.5, 1.0]
	gradient.colors = [colour, colour, Color(colour, 0.0)]
	return gradient
