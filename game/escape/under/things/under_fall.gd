class_name UnderFall
extends UnderThing
## An `under_fall n=<1 to 3> size=<w>x<h>` marker: a roof fall that closes the gallery. A charge
## opens it. The charge is lit from the west, and its fuse gives the player time to get away.

const GROUP: StringName = &"under_falls"

var number: int = 1

## Seconds until the blast, or below zero while no charge is lit.
var fuse: float = -1.0

var _size: Vector2 = Vector2.ONE
var _body: StaticBody2D = null
var _pile: Node2D = Node2D.new()
var _until_tick: float = 0.0
var _noise: NoiseEmitter = null
var _tuning: TuningTable = Content.tuning(&"under")


func map_setup(from: MapMarker) -> void:
	super(from)
	number = marker.text("n", "1").to_int()
	_size = UnderSystem.size_of(marker)


func _ready() -> void:
	add_to_group(GROUP)
	_noise = add_noise()
	_noise.position = _middle()
	add_child(_pile)
	_heap_up()
	var hold: float = _tuning.number("fall.set_seconds")
	# On the west side, half a step in front of the stones.
	var at: Vector2 = Vector2(-Units.m(0.75), _middle().y)
	var spot: Interactable = add_interactable(&"under.use.charge", hold, 0.9, at)
	spot.condition = func(_actor: Node) -> bool: return can_be_set()
	spot.interacted.connect(func(_actor: Node) -> void: light_fuse())
	_sync()


func _physics_process(delta: float) -> void:
	_sync()
	if fuse < 0.0:
		return
	fuse -= delta
	_until_tick -= delta
	if _until_tick <= 0.0:
		# Faster and faster.
		_until_tick = clampf(fuse * 0.18, 0.12, 0.8)
		Services.audio.play_at(&"sfx.military.mine_tick", _charge_at(), level())
	queue_redraw()
	if fuse <= 0.0:
		blow()


## One after the other: nobody can reach the second before the first is open.
func can_be_set() -> bool:
	return fuse < 0.0 and not system().is_blown(number) and system().next_fall() == number


func light_fuse() -> void:
	fuse = _tuning.number("fall.fuse_seconds")
	_until_tick = 0.0
	Services.audio.play_at(&"sfx.under.charge_set", _charge_at(), level())
	Events.ui.toast_requested.emit(&"under.toast.fuse", {})


func blow() -> void:
	fuse = -1.0
	queue_redraw()
	var blast: Dictionary = _tuning.table("fall.blast")
	var at: Vector2 = _charge_at()
	Events.fx.effect_requested.emit(&"fx.weapons.explosion", at, level(), {})
	Events.fx.effect_requested.emit(&"fx.dust", global_position + _middle(), level(), {})
	Events.fx.shake_requested.emit(0.8, 0.6)
	Services.audio.play_at(&"sfx.weapon.explosion", at, level())
	var reach: float = blast["radius_m"] as float
	WeaponBlast.hurt(self, at, level(), reach, blast, blast["edge"] as float, null)
	system().note_blown(number)
	_sync()
	_noise.emit_noise(&"noise.under.charge")


func _middle() -> Vector2:
	return (_size - Vector2.ONE) * Units.PER_METRE / 2.0


func _charge_at() -> Vector2:
	return global_position + Vector2(-Units.m(0.65), _middle().y)


## The stones follow what the system remembers, also after loading a save.
func _sync() -> void:
	var is_shut: bool = not system().is_blown(number)
	_pile.visible = is_shut
	if is_shut == (_body != null):
		return
	if not is_shut:
		_body.queue_free()
		_body = null
		return
	_body = StaticBody2D.new()
	_body.collision_layer = Layers.bit(Layers.Category.SOLID, level())
	_body.collision_mask = 0
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = _size * Units.PER_METRE
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = box
	shape.position = _middle()
	_body.add_child(shape)
	var shade: LightOccluder2D = LightOccluder2D.new()
	shade.occluder = OccluderPolygon2D.new()
	var rect: Rect2 = Rect2(_middle() - box.size / 2.0, box.size)
	shade.occluder.polygon = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	shade.occluder_light_mask = Layers.light_bit(level())
	_body.add_child(shade)
	add_child(_body)


func _heap_up() -> void:
	var random: RandomNumberGenerator = Rng.fixed(&"under_fall", StringName(str(number)))
	for y: int in int(_size.y):
		for x: int in int(_size.x):
			for asset: StringName in [&"sprite.world.rubble", &"sprite.world.rock"]:
				var stone: Sprite2D = Assets.sprite(asset)
				stone.position = Vector2(x, y) * Units.PER_METRE
				stone.position += Vector2(random.randf_range(-7, 7), random.randf_range(-7, 7))
				stone.rotation = random.randf() * TAU
				stone.light_mask = Layers.light_bit(level())
				_pile.add_child(stone)


## The burning end of the fuse.
func _draw() -> void:
	if fuse < 0.0:
		return
	var at: Vector2 = to_local(_charge_at())
	draw_rect(Rect2(at - Vector2(5, 7), Vector2(10, 14)), Color("#8a3b2a"))
	var glow: float = 0.6 + 0.4 * sin(fuse * 30.0)
	draw_circle(at + Vector2(-6, -8), 2.0 + 1.5 * glow, Color(1.0, 0.8, 0.4))
