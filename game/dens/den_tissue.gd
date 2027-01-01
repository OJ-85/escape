class_name DenTissue
extends Node
## A visual attached to an existing piece of the den. Only the picture changes size.

enum Kind { THREAD, COCOON, WALL, PLUG, BLOOM }
const PROPS := {
	&"sprite.world.den_threads": Kind.THREAD,
	&"sprite.world.den_threads_thin": Kind.THREAD,
	&"sprite.world.den_cocoon": Kind.COCOON,
}

var kind: Kind
var spread: float = 0.
var tremor: float = 0.
var _level: Layers.Level
var _picture: Sprite2D
var _rest: Transform2D
var _time: float
var _sample: float
var _light: float
var _petals: Array[Sprite2D] = []


static func dress(chunk: MapChunk) -> void:
	# Hang one fringe from a solid lintel with a floor beneath it.
	var walls := MapPart.rects(chunk.part.solid, 1.)
	for wall: Rect2 in walls:
		var x := floori(wall.get_center().x)
		var y := int(wall.end.y)
		if wall.size.x < 5. or wall.size.y != 1. or y >= chunk.part.ground.size():
			continue
		var strip := Rect2(x - 2, y, 4, 1)
		var row := chunk.part.ground[y].substr(x - 2, 4)
		if row.length() != 4 or row.contains("."):
			continue
		if walls.any(func(other: Rect2) -> bool: return strip.intersects(other)):
			continue
		if chunk.markers.any(
			func(m: MapMarker) -> bool:
				return strip.has_point(Vector2(m.cell - chunk.part.chunk * MapPart.CELLS))
		):
			continue
		var fringe := Assets.sprite(&"sprite.world.den_wall_growth")
		fringe.position = Vector2(x, wall.end.y + .08) * Units.PER_METRE
		fringe.z_index = MapChunk.PROP_Z
		fringe.light_mask = Layers.light_bit(chunk.part.level)
		chunk.add_child(fringe)
		attach(fringe, Kind.WALL, chunk.part.level)
		break
	var types: Dictionary[Texture2D, int] = {}
	for id: StringName in PROPS:
		if chunk.part.prop_assets.has(String(id)):
			types[Assets.texture(id)] = PROPS[id]
	if types.is_empty():
		return
	for node: Node in chunk.get_children():
		var prop := node as Sprite2D
		if prop != null and types.has(prop.texture):
			attach(prop, types[prop.texture] as Kind, chunk.part.level)


static func attach(prop: Sprite2D, type: Kind, level: Layers.Level) -> DenTissue:
	var tissue := DenTissue.new()
	tissue.kind = type
	tissue._level = level
	tissue._picture = prop
	prop.add_child(tissue)
	return tissue


func _ready() -> void:
	_rest = _picture.transform
	_time = fposmod(_picture.global_position.dot(Vector2(.061, .043)), TAU)
	_sample = _time * .023
	if kind == Kind.THREAD:
		Events.senses.noise_emitted.connect(_step)
	elif kind == Kind.BLOOM:
		for i: int in 6:
			var petal := Assets.sprite(&"sprite.world.den_petal")
			petal.light_mask = _picture.light_mask
			_picture.add_child(petal)
			_petals.append(petal)
	_breathe(0.)


func _step(sound: NoiseEvent) -> void:
	if sound.level != _level or sound.id not in [&"noise.walk", &"noise.sprint"]:
		return
	var distance := sound.position.distance_to(_picture.global_position)
	tremor = maxf(tremor, clampf(1. - distance / Units.m(2.), 0., 1.))


func _physics_process(delta: float) -> void:
	if not _picture.is_visible_in_tree():
		return
	_sample -= delta
	if _sample <= 0.:
		_sample += .15
		var lights := LightingSystem.current(get_tree())
		if lights != null:
			var at := _picture.global_position
			var exposure := LightMeter.measure(lights, at, _level).x
			_light = clampf((exposure - lights.ambient_exposure(at, _level)) * 2.5, 0., 1.)
	_breathe(delta)


func _breathe(delta: float) -> void:
	var calm := AccessFlash.is_calm()
	var pace := .32 if calm else 1.
	_time += delta * pace
	spread = move_toward(spread, 1. - _light, delta * pace * (1.7 if _light > .2 else .56))
	tremor = maxf(0., tremor - delta * 2.5)
	var breath := sin(_time * 2.35) * (.012 if calm else .04)
	var stretch := Vector2(1. + breath, 1. - breath * .6)
	var turn := 0.
	match kind:
		Kind.THREAD:
			turn = sin(_time * 57.) * .068 * tremor * pace
			stretch *= .66 + .39 * spread
		Kind.WALL:
			stretch.x = 1.
			stretch.y *= .68 + .37 * spread
		Kind.COCOON, Kind.PLUG:
			stretch *= .86 + .15 * spread
		Kind.BLOOM:
			var opening := spread * (.92 + .08 * sin(_time * 1.4))
			stretch *= .78 + .23 * opening
			for i: int in _petals.size():
				var angle := i * TAU / 6. + .48 * opening
				var petal := _petals[i]
				petal.position = Vector2.from_angle(angle) * (18. + opening * 38.)
				petal.rotation = angle + .85 - .66 * opening
				petal.scale = Vector2(.64 + .35 * opening, .7)
	var pose := _rest.rotated_local(turn).scaled_local(stretch)
	if kind == Kind.WALL:
		# Keep the edge at the wall pinned while the hanging tubes draw back.
		pose.origin += (pose.y - _rest.y) * 70.
	_picture.transform = pose
