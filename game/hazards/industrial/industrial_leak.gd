class_name IndustrialLeak
extends IndustrialThing
## A `gas_leak line=<name> radius_m=<metres>` marker: a cracked pipe. Gas gathers around it while
## its valve is open. It takes the breath of whoever has no respirator, and a shot, a flame or a
## spark sets it off.

const GROUP: StringName = &"industrial_leaks"
const RESPIRATOR: StringName = &"item.respirator"
const COLOUR: Color = Color(0.62, 0.72, 0.6, 0.3)
const LOW_COLOUR: Color = Color(0.5, 0.58, 0.44, 0.4)
## Between a flame and the blast, so that a row of pockets goes off one after the other.
const FUSE_SECONDS: float = 0.12

var line: StringName = &""
var radius_m: float = 3.0
var pocket: IndustrialGasPocket = IndustrialGasPocket.new()

var _fuse: float = -1.0
var _until_breath: float = 0.0
var _until_cough: float = 0.0
var _voice: int = AudioService.NO_VOICE
var _clouds: Node2D = Node2D.new()
var _noise: NoiseEmitter = NoiseEmitter.new()


func _init() -> void:
	super()
	add_child(_clouds)
	add_child(_noise)


func map_setup(from: MapMarker) -> void:
	super(from)
	line = StringName(from.text("line"))
	radius_m = from.props.get("radius_m", 3.0) as float


func _enter_tree() -> void:
	super()
	add_to_group(GROUP)


func _ready() -> void:
	show_sprite(&"sprite.stacks.leak", FLAT_Z)
	_add_cloud(COLOUR, 40, 2.4, 3.4, OVERHEAD_Z)
	_add_cloud(LOW_COLOUR, 22, 1.6, 2.6, FLAT_Z + 1)
	# It has been leaking since long before anybody came.
	pocket.fill = 1.0 if plant.is_open(line) else 0.0
	Events.senses.noise_emitted.connect(_on_noise)
	_show()


func _exit_tree() -> void:
	_hush()


func _physics_process(delta: float) -> void:
	pocket.advance(delta, plant.is_open(line))
	_show()
	if _fuse >= 0.0:
		_fuse -= delta
		if _fuse < 0.0:
			_burn()
		return
	_until_breath -= delta
	_until_cough -= delta
	if _until_breath <= 0.0 and pocket.is_choking():
		var pause: float = _tuning.number("gas.breath_seconds")
		_until_breath = pause
		_choke(pause)


## Whether a flame at a place would set off this gas.
func reaches(at: Vector2, on: Layers.Level, flame_m: float = 0.0) -> bool:
	if on != level() or not pocket.can_burn():
		return false
	var reach: float = Units.m(radius_m * pocket.fill + flame_m)
	return (
		at.distance_to(global_position) <= reach
		and SightQuery.is_clear(self, at, global_position, on)
	)


func ignite() -> void:
	if _fuse < 0.0 and pocket.can_burn():
		_fuse = FUSE_SECONDS


## Sets off every pocket that a flame touches. Sparks call it, and anything else may.
static func ignite_at(tree: SceneTree, at: Vector2, on: Layers.Level, flame_m: float = 0.0) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var leak: IndustrialLeak = node as IndustrialLeak
		if leak.reaches(at, on, flame_m):
			leak.ignite()


func _burn() -> void:
	var strength: float = pocket.burn()
	if strength <= 0.0:
		return
	burst(global_position, "blast", DamageInfo.FIRE, strength)
	_noise.emit_noise(&"noise.industrial.blast")
	Services.audio.play_at(&"sfx.weapon.explosion", global_position, level())
	Services.audio.play_at(&"sfx.industrial.ignite", global_position, level())
	Events.fx.effect_requested.emit(&"fx.industrial.blast", global_position, level(), {})
	Events.fx.shake_requested.emit(0.8, 0.4)
	IndustrialEvents.bus().gas_burned.emit(global_position, level(), strength)


## Guns, bombs and flares are told apart from footsteps by the noise they make.
func _on_noise(noise: NoiseEvent) -> void:
	var flames: Dictionary = _tuning.table("gas.igniters")
	if flames.has(String(noise.id)):
		var flame_m: float = flames[String(noise.id)] as float
		if reaches(noise.position, noise.level, flame_m):
			ignite()


func _choke(seconds: float) -> void:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(radius_m * pocket.fill)
	for box: Hurtbox in boxes_in(circle, global_position, false):
		var stamina: MeterComponent = MeterComponent.of(box, MeterComponent.STAMINA)
		if stamina == null or _is_masked(box):
			continue
		stamina.value -= _tuning.number("gas.stamina_per_second") * seconds
		if _until_cough <= 0.0:
			_until_cough = _tuning.number("gas.cough_seconds")
			Services.audio.play_at(&"sfx.viral.cough", box.global_position, level())
			var emitter: NoiseEmitter = NoiseEmitter.of(box)
			if emitter != null:
				emitter.emit_noise(&"noise.industrial.cough")


static func _is_masked(entity: Node) -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(entity)
	var mask: ItemStack = inventory.worn(&"head") if inventory != null else null
	return mask != null and mask.item_id == RESPIRATOR


func _show() -> void:
	_clouds.modulate.a = pocket.fill
	_clouds.visible = pocket.fill > 0.02
	if plant.is_open(line) and _voice == AudioService.NO_VOICE:
		_voice = Services.audio.play_on(&"sfx.industrial.leak", self)
	elif not plant.is_open(line):
		_hush()


func _hush() -> void:
	if _voice != AudioService.NO_VOICE:
		Services.audio.stop(_voice, 0.6)
		_voice = AudioService.NO_VOICE


func _add_cloud(colour: Color, count: int, size_m: float, life: float, z: int) -> void:
	var cloud: CPUParticles2D = CPUParticles2D.new()
	cloud.texture = Assets.texture(&"sprite.fx.particle_soft")
	cloud.amount = count
	cloud.lifetime = life
	cloud.lifetime_randomness = 0.4
	cloud.preprocess = life
	# Always the same cloud, so that pictures of it can be compared.
	cloud.use_fixed_seed = true
	cloud.seed = count
	cloud.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = Units.m(radius_m) * 0.8
	cloud.gravity = Vector2.ZERO
	cloud.spread = 180.0
	cloud.initial_velocity_max = Units.m(0.3)
	var size: float = Units.m(size_m) / cloud.texture.get_height()
	cloud.scale_amount_min = size * 0.6
	cloud.scale_amount_max = size * 1.3
	var ramp: Gradient = Gradient.new()
	ramp.offsets = [0.0, 0.3, 1.0]
	ramp.colors = [Color(colour, 0.0), colour, Color(colour, 0.0)]
	cloud.color_ramp = ramp
	cloud.z_index = z
	cloud.light_mask = Layers.light_bit(level())
	_clouds.add_child(cloud)
