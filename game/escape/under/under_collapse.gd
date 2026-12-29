class_name UnderCollapse
extends Node2D
## The mine coming down behind the player. The front runs along the path of the gallery at a
## steady speed, after a head start. Whatever it has passed is buried.

const TICK_SECONDS: float = 0.25
const DUST_SECONDS: float = 0.2
const STONES_KEPT: int = 150
const SEEN_M: float = 20.0
const PUFFS: int = 18
const DUST: Color = Color(0.62, 0.53, 0.42, 0.2)

## How far the front has come along the path, in world units.
var front: float = 0.0
## Seconds before it moves.
var head_start: float = 0.0
var speed: float = 0.0

var _path: Curve2D = null
var _system: UnderSystem = null
var _clock: float = 0.0
var _until_tick: float = 0.0
var _until_dust: float = 0.0
var _next_stones: float = 0.0
var _voice: int = AudioService.NO_VOICE
var _random: RandomNumberGenerator = Rng.fixed(&"under_collapse", &"stones")
var _stones: Array[Sprite2D] = []
var _puff: GradientTexture2D = _soft_round()
var _tuning: TuningTable = Content.tuning(&"under")


## `path` is in world coordinates, from where the roof breaks first to the way out.
func _init(system: UnderSystem = null, path: Curve2D = null) -> void:
	_system = system
	_path = path
	name = "Collapse"
	speed = Units.m(mode_value("collapse.speed_mps"))
	head_start = mode_value("collapse.head_start_seconds")


## A value that `content/tuning/under.json` lists for each difficulty.
static func mode_value(path: String, mode: StringName = &"") -> float:
	var id: StringName = mode if mode != &"" else RunMode.current().id
	return Content.tuning(&"under").number("%s.%s" % [path, id])


## The seconds the player has, from the blast to the ladder.
static func par_seconds(length: float, mode: StringName) -> float:
	var pace: float = Units.m(mode_value("collapse.speed_mps", mode))
	return mode_value("collapse.head_start_seconds", mode) + length / pace


func _ready() -> void:
	z_as_relative = false
	z_index = Layers.z_for(Layers.Level.BELOW) + 30
	# Seen without a light, like the crescendo of the Deep Choir: it has to be fair.
	var plain: CanvasItemMaterial = CanvasItemMaterial.new()
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = plain
	# What little light there is catches in the dust, so the stones show below it.
	var glow: WorldLight = WorldLight.new()
	glow.color = Color("#e0c49a")
	glow.radius_m = 5.0
	glow.brightness = 0.45
	add_child(glow)
	glow.range_item_cull_mask = Layers.light_bit(Layers.Level.BELOW)
	glow.shadow_item_cull_mask = Layers.light_bit(Layers.Level.BELOW)
	Services.audio.play_ui(&"sfx.under.collapse")


func _physics_process(delta: float) -> void:
	_clock += delta
	global_position = _path.sample_baked(front)
	if _voice == AudioService.NO_VOICE:
		_voice = Services.audio.play_on(&"sfx.under.rumble", self)
	if head_start > 0.0:
		head_start -= delta
	else:
		front = minf(front + speed * delta, _path.get_baked_length())
	_drop_stones()
	_until_dust -= delta
	if _until_dust <= 0.0:
		_until_dust = DUST_SECONDS
		var level: Layers.Level = Layers.Level.BELOW
		Events.fx.effect_requested.emit(&"fx.dust", global_position, level, {})
		Events.fx.shake_requested.emit(_shake(), 0.3)
	_until_tick -= delta
	if _until_tick <= 0.0:
		_until_tick = TICK_SECONDS
		_bury()
	queue_redraw()


## For a loaded game: the roof has already come down as far as `at`. The last stretch of stones is
## put there, the rest is out of sight.
func start_at(at: float) -> void:
	front = at
	_next_stones = maxf(at - Units.m(SEEN_M), 0.0)


func stop() -> void:
	set_physics_process(false)
	if _voice != AudioService.NO_VOICE:
		Services.audio.stop(_voice, 0.5)
		_voice = AudioService.NO_VOICE


func _exit_tree() -> void:
	stop()


## How far ahead of the front a place is, in metres. Below zero it is buried.
func lead_m(at: Vector2) -> float:
	return Units.to_metres(_path.get_closest_offset(at) - front)


func _bury() -> void:
	if head_start > 0.0:
		return
	var player: Node2D = _system.player_body()
	if player != null and lead_m(player.global_position) < 0.0:
		var harm: float = _tuning.number("collapse.damage_per_second") * TICK_SECONDS
		var info: DamageInfo = DamageInfo.create(harm, DamageInfo.BLUNT)
		info.level = Layers.Level.BELOW
		info.position = player.global_position
		HealthComponent.of(player).apply_damage(info)
	for infected: Infected in _system.infected_inside():
		if lead_m(infected.global_position) < -0.5:
			var info: DamageInfo = DamageInfo.create(infected.def.health * 100.0, DamageInfo.FALL)
			HealthComponent.of(infected).apply_damage(info)


## Closer is stronger.
func _shake() -> float:
	var player: Node2D = _system.player_body()
	if player == null:
		return 0.0
	return clampf(remap(lead_m(player.global_position), 0.0, 20.0, 0.5, 0.12), 0.1, 0.5)


func _drop_stones() -> void:
	while _next_stones <= front and _next_stones < _path.get_baked_length():
		var at: Vector2 = _path.sample_baked(_next_stones)
		for asset: StringName in [
			&"sprite.world.rubble", &"sprite.world.rock", &"sprite.world.rubble"
		]:
			var stone: Sprite2D = Assets.sprite(asset)
			stone.top_level = true
			stone.position = (
				at + Vector2(_random.randf_range(-46, 46), _random.randf_range(-46, 46))
			)
			stone.rotation = _random.randf() * TAU
			stone.light_mask = Layers.light_bit(Layers.Level.BELOW)
			stone.z_as_relative = false
			stone.z_index = Layers.z_for(Layers.Level.BELOW) - 8
			add_child(stone)
			_stones.append(stone)
		_next_stones += Units.m(0.7)
	while _stones.size() > STONES_KEPT:
		(_stones.pop_front() as Sprite2D).queue_free()


## A wall of dust that rolls ahead of the stones.
func _draw() -> void:
	for index: int in PUFFS:
		var turn: float = index * 2.4 + sin(_clock * 1.3 + index) * 0.25
		var reach: float = 3.4 * index + 6.0 * sin(_clock * 3.0 + index * 1.7)
		var size: float = 74.0 + 16.0 * sin(_clock * 2.1 + index * 0.9)
		var corner: Vector2 = Vector2.from_angle(turn) * reach - Vector2.ONE * size
		var shade: Color = DUST.darkened(0.25 * (index % 3))
		draw_texture_rect(_puff, Rect2(corner, Vector2.ONE * size * 2.0), false, shade)


static func _soft_round() -> GradientTexture2D:
	var round_shape: GradientTexture2D = GradientTexture2D.new()
	round_shape.fill = GradientTexture2D.FILL_RADIAL
	round_shape.fill_from = Vector2(0.5, 0.5)
	round_shape.fill_to = Vector2(1.0, 0.5)
	round_shape.gradient = Gradient.new()
	round_shape.gradient.set_color(0, Color.WHITE)
	round_shape.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return round_shape
