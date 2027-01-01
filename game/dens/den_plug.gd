class_name DenPlug
extends DenPart
## A `den_plug size=<width>x<height>` marker: growth that has closed a passage. It parts for the
## infected and for nobody else. A knife gets through, slowly, and the pack hears it.

const FOLK_SECONDS: float = 0.25

var is_cut: bool = false

var _size: Vector2i = Vector2i.ONE
var _body: StaticBody2D = null
var _growth: Node2D = Node2D.new()
var _until_folk: float = 0.0
## Who may pass. The list of the engine cannot be asked, it trips over those who are gone.
var _folk: Dictionary[int, bool] = {}
var _spot: Interactable = null


func _init() -> void:
	super()
	var saveable: Saveable = Saveable.new()
	saveable.name = "Saveable"
	add_child(saveable)


func map_setup(from: MapMarker) -> void:
	super(from)
	_size = size_of(marker)


func _ready() -> void:
	add_child(_growth)
	_grow()
	var reach: float = maxf(_size.x, _size.y) / 2.0 + 0.6
	_spot = add_interactable(&"dens.cut_plug", number("plug.hold_seconds"), reach, _middle())
	_spot.interacted.connect(func(_actor: Node) -> void: cut())
	_refresh()


func _physics_process(delta: float) -> void:
	_until_folk -= delta
	if _body == null or _until_folk > 0.0:
		return
	_until_folk = FOLK_SECONDS
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var body: PhysicsBody2D = node as PhysicsBody2D
		if body != null and not _folk.has(body.get_instance_id()):
			_folk[body.get_instance_id()] = true
			_body.add_collision_exception_with(body)
			body.add_collision_exception_with(_body)


func cut() -> void:
	if is_cut:
		return
	is_cut = true
	Services.audio.play_at(&"sfx.dens.cut", global_position + _middle(), level())
	be_heard(&"noise.dens.plug")
	_refresh()


func save_state() -> Dictionary:
	return {"cut": is_cut}


func load_state(state: Dictionary) -> void:
	is_cut = state["cut"] as bool
	if is_node_ready():
		_refresh()


func _refresh() -> void:
	_spot.enabled = not is_cut
	_growth.visible = not is_cut
	if is_cut and _body != null:
		_body.queue_free()
		_body = null
	elif not is_cut and _body == null:
		_close()


func _close() -> void:
	_folk.clear()
	_body = StaticBody2D.new()
	_body.collision_layer = Layers.bit(Layers.Category.SOLID, level())
	_body.collision_mask = 0
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(_size) * Units.PER_METRE
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = box
	shape.position = _middle()
	_body.add_child(shape)
	var shade: LightOccluder2D = LightOccluder2D.new()
	shade.occluder = OccluderPolygon2D.new()
	# Thinner than the growth, so that a torch shows it.
	var half: Vector2 = (box.size / 2.0 - Vector2.ONE * 12.0).max(Vector2.ONE * 3.0)
	shade.occluder.polygon = [
		_middle() - half,
		_middle() + Vector2(half.x, -half.y),
		_middle() + half,
		_middle() + Vector2(-half.x, half.y)
	]
	shade.occluder_light_mask = Layers.light_bit(level())
	_body.add_child(shade)
	add_child(_body)


func _middle() -> Vector2:
	return Vector2(_size - Vector2i.ONE) * Units.PER_METRE / 2.0


func _grow() -> void:
	# Looks only, but the same every time.
	var random: RandomNumberGenerator = Rng.fixed(&"den_plug", marker.save_id)
	for y: int in _size.y:
		for x: int in _size.x:
			var clump: Sprite2D = Assets.sprite(&"sprite.dens.plug")
			clump.position = Vector2(x, y) * Units.PER_METRE
			clump.rotation = random.randi_range(0, 3) * PI / 2.0 + random.randf_range(-0.3, 0.3)
			clump.scale *= random.randf_range(1.15, 1.4)
			clump.light_mask = Layers.light_bit(level())
			_growth.add_child(clump)
			DenTissue.attach(clump, DenTissue.Kind.PLUG, level())
