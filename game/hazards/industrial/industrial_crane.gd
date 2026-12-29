class_name IndustrialCrane
extends IndustrialThing
## A `crane line=<name> circuit=<name> way=<cells>x<cells> [drops_s=<seconds>]` marker: a load
## that travels overhead from this cell to the other end of its track. Whoever stands in its
## shadow when it comes down is crushed. `drops_s` is for a bad brake: it lets go by itself.

const GROUP: StringName = &"industrial_cranes"
const LOAD_SIZE: Vector2 = Vector2(80.0, 64.0)
## How much bigger the load looks when it hangs high.
const LOOM: float = 0.35
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.42)
const DANGER: Color = Color(1.0, 0.55, 0.15, 0.85)

var line: StringName = &""
var circuit: StringName = &""
var cycle: IndustrialCraneCycle = null

var _way: Vector2 = Vector2.ZERO
var _shadow: Node2D = Node2D.new()
var _load: Sprite2D = null
var _trolley: Sprite2D = null
var _block: StaticBody2D = StaticBody2D.new()
var _block_shape: CollisionShape2D = CollisionShape2D.new()
var _noise: NoiseEmitter = NoiseEmitter.new()


func _init() -> void:
	super()
	add_child(_shadow)
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = LOAD_SIZE
	_block_shape.shape = box
	_block_shape.disabled = true
	_block.add_child(_block_shape)
	add_child(_block)
	add_child(_noise)


func map_setup(from: MapMarker) -> void:
	super(from)
	line = StringName(from.text("line"))
	circuit = StringName(from.text("circuit"))
	# A minus is not possible in a legend, so tracks run right or down.
	var cells: PackedStringArray = from.text("way", "8x0").split("x")
	_way = Vector2(cells[0].to_float(), cells[1].to_float()) * Units.PER_METRE
	cycle = IndustrialCraneCycle.new(
		Units.to_metres(_way.length()), from.text("drops_s").to_float()
	)


func _enter_tree() -> void:
	super()
	add_to_group(GROUP)


func _ready() -> void:
	_block.collision_layer = Layers.bit(Layers.Category.LOW, level())
	_block.collision_mask = 0
	_shadow.z_index = FLAT_Z
	_shadow.draw.connect(_draw_shadow)
	_add_track()
	_load = Assets.sprite(&"sprite.stacks.crane_load")
	_trolley = Assets.sprite(&"sprite.stacks.crane_trolley")
	for part: Sprite2D in [_load, _trolley]:
		part.light_mask = Layers.light_bit(level())
		add_child(part)
	_trolley.z_index = OVERHEAD_Z + 4
	_show()


func _physics_process(delta: float) -> void:
	var news: IndustrialCraneCycle.News = cycle.advance(delta, plant.is_live(circuit))
	if news == IndustrialCraneCycle.News.LANDED:
		_land()
	elif news == IndustrialCraneCycle.News.LIFTED:
		_block_shape.set_deferred(&"disabled", true)
	_show()


## Lets the load fall. Returns false when it is not hanging.
func release() -> bool:
	if not cycle.release():
		return false
	Services.audio.play_at(&"sfx.industrial.crane", load_position(), level())
	return true


## What is right below the load.
func load_position() -> Vector2:
	return global_position + _way * cycle.place


static func of_line(tree: SceneTree, location: MapLocation, wanted: StringName) -> IndustrialCrane:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var crane: IndustrialCrane = node as IndustrialCrane
		if crane.line == wanted and crane.marker.location == location:
			return crane
	return null


func _land() -> void:
	_block.position = _way * cycle.place
	burst(load_position(), "load", DamageInfo.BLUNT, 1.0)
	_block_shape.set_deferred(&"disabled", false)
	_noise.global_position = load_position()
	_noise.emit_noise(&"noise.industrial.load")
	Services.audio.play_at(&"sfx.industrial.crane_drop", load_position(), level())
	Events.fx.effect_requested.emit(&"fx.industrial.landing", load_position(), level(), {})
	Events.fx.shake_requested.emit(0.7, 0.35)
	IndustrialEvents.bus().load_landed.emit(load_position(), level())


func _show() -> void:
	var here: Vector2 = _way * cycle.place
	var height: float = cycle.height()
	_shadow.position = here
	_shadow.queue_redraw()
	_trolley.position = here
	_load.position = here
	_load.scale = Vector2.ONE * Units.ART_SCALE * (1.0 + LOOM * height)
	_load.z_index = OVERHEAD_Z if height > 0.15 else 0


func _draw_shadow() -> void:
	var height: float = cycle.height()
	var size: Vector2 = LOAD_SIZE * (1.0 + 0.25 * height)
	_shadow.draw_rect(Rect2(-size / 2.0, size), Color(SHADOW, SHADOW.a * (1.0 - 0.45 * height)))
	if cycle.phase == IndustrialCraneCycle.Phase.WARNING:
		var reach: float = Units.m(_tuning.number("load.radius_m"))
		_shadow.draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, DANGER, 2.0)


## The girder it runs along, piece by piece.
func _add_track() -> void:
	var piece: float = Units.m(4.0)
	var length: float = _way.length()
	for index: int in ceili(length / piece):
		var girder: Sprite2D = Assets.sprite(&"sprite.stacks.girder")
		girder.position = _way.normalized() * minf((index + 0.5) * piece, length - piece / 2.0)
		girder.rotation = _way.angle()
		girder.z_index = OVERHEAD_Z + 2
		girder.light_mask = Layers.light_bit(level())
		add_child(girder)
