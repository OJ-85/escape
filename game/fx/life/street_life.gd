class_name StreetLife
extends Node2D
## Only in play. Work on the drawn props, never on a map's bodies, markers or random streams.

const ALTERNATES: Array[String] = [
	"leaves", "leaves_small", "rubble", "papers", "oil_stain", "puddle"
]
const CROWNS: Array[String] = ["tree_leafy", "tree_dead", "tree_pine", "bush", "hedge"]

var _neighbourhood: Dictionary[MapChunk, Array] = {}
var _details: Dictionary[MapChunk, Array] = {}
var _bounds: Dictionary[MapChunk, Rect2] = {}
var _air := StreetAir.new()
var _variants: Dictionary[StringName, Texture2D] = {}
var _tuning: TuningTable = Content.tuning(&"life")
var _meshes: Dictionary[Vector2, QuadMesh] = {}
var _seconds: float = 0.0


func _ready() -> void:
	process_priority = 112
	add_child(_air)
	var events: WorldMapEvents = Events.domain(&"world_map") as WorldMapEvents
	events.chunk_loaded.connect(watch)
	events.chunk_unloading.connect(forget)
	# PlayScene attaches after the first chunks have already arrived.
	for kind: String in ALTERNATES:
		for i: int in range(2, 5):
			var key := StringName("sprite.world.%s_%d" % [kind, i])
			_variants[key] = Assets.texture(key)
	var streamer := WorldStreamer.current(get_tree())
	if streamer != null:
		for chunk: MapChunk in streamer.chunks():
			if chunk.is_built:
				watch(chunk)


func watch(chunk: MapChunk) -> void:
	if _neighbourhood.has(chunk) or _details.has(chunk):
		return
	var plants: Array[WindProp] = []
	var details: Array[StreetDetail] = []
	var index := 0
	# MapChunk builds direct prop sprites in part order before it adds markers.
	for node: Node in chunk.get_children():
		if index == chunk.part.prop_assets.size():
			break
		if not node is Sprite2D or (node as Sprite2D).z_index != MapChunk.PROP_Z:
			continue
		var sprite := node as Sprite2D
		var id := chunk.part.prop_assets[index]
		index += 1
		var kind := id.trim_prefix("sprite.world.")
		if kind in ALTERNATES:
			var variant := 1 + (hash([Rng.run_seed, sprite.global_position, id]) & 3)
			if variant > 1:
				sprite.texture = _variants[StringName("%s_%d" % [id, variant])]
		if chunk.part.level != Layers.Level.BELOW and (kind in CROWNS or kind in WindProp.LOOSE):
			var mesh: QuadMesh = null
			if kind in CROWNS:
				mesh = _sheet(sprite.texture.get_size())
			plants.append(WindProp.new(sprite, kind, mesh))
		var effect := StreetDetail.choose(
			kind, hash([id, sprite.global_position, Rng.run_seed]) % 10
		)
		if effect != StreetDetail.Kind.NONE:
			details.append(StreetDetail.new(sprite, effect))
	if not details.is_empty() or not plants.is_empty():
		_bounds[chunk] = chunk.location.chunk_bounds(chunk.part.chunk)
	if not details.is_empty():
		_details[chunk] = details
	if not plants.is_empty():
		_neighbourhood[chunk] = plants


func _sheet(size: Vector2) -> QuadMesh:
	if not _meshes.has(size):
		var sheet := QuadMesh.new()
		sheet.size = size
		sheet.subdivide_width = 7 if size.x > size.y else 5
		sheet.subdivide_depth = 3
		_meshes[size] = sheet
	return _meshes[size]


func forget(chunk: MapChunk) -> void:
	_neighbourhood.erase(chunk)
	_details.erase(chunk)
	_bounds.erase(chunk)


func _process(delta: float) -> void:
	var sky := WeatherSystem.current(get_tree())
	var senses := SensesSystem.current(get_tree())
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	advance(
		delta, view, sky.storm() if sky != null else 0.0, senses.field if senses != null else null
	)


func advance(delta: float, view: Rect2, storm: float, sight: SightField) -> void:
	_seconds += delta
	var wind := Vector2(-0.42 - 0.3 * storm, 1.0).normalized()
	var reach := lerpf(_tuning.number("breeze_m"), _tuning.number("storm_m"), storm)
	_street(delta, view, wind * (0.6 + storm), sight)
	var nearby: Array[Node2D] = []
	var sampled := false
	var area := view.grow(Units.m(2.0))
	for chunk: MapChunk in _neighbourhood:
		if (
			not is_instance_valid(chunk)
			or not is_instance_valid(chunk.location)
			or not chunk.is_visible_in_tree()
			or not area.intersects(_bounds[chunk])
		):
			continue
		for plant: WindProp in _neighbourhood[chunk]:
			if not plant.in_view(view, chunk.part.level, sight):
				continue
			if plant.brush and not sampled:
				nearby = _people(area)
				sampled = true
			plant.sway(_seconds, wind, Units.m(reach), storm)
			if plant.brush:
				plant.part_around(nearby, chunk.part.level, delta, _tuning)


func _people(view: Rect2) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for group: StringName in [Groups.PLAYER, Groups.HUMAN, Groups.INFECTED]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var actor := node as Node2D
			if (
				actor != null
				and actor.modulate.a > 0.01
				and actor.is_visible_in_tree()
				and view.has_point(actor.global_position)
			):
				result.append(actor)
	return result


func _street(delta: float, view: Rect2, wind: Vector2, sight: SightField) -> void:
	var player := get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var viewer := player.global_position if player != null else Vector2.INF
	var level := LevelBody.level_of(player) if player != null else Layers.Level.STREET
	_air.sample(_seconds, viewer, level, view, sight)
	var flee := Units.m(_tuning.number("flee_m"))
	var flash := 0.0 if AccessFlash.is_calm() else AccessFlash.amount()
	var area := view.grow(Units.m(7.5))
	for chunk: MapChunk in _details:
		if (
			not is_instance_valid(chunk)
			or not is_instance_valid(chunk.location)
			or not chunk.is_visible_in_tree()
			or not area.intersects(_bounds[chunk])
		):
			continue
		for detail: StreetDetail in _details[chunk]:
			var point := detail.global_position
			if (
				chunk.part.level != level
				or not view.has_point(point)
				or (sight != null and not sight.reaches(point))
			):
				detail.hide()
				continue
			detail.step(delta, _seconds, wind, flash, viewer, flee)
