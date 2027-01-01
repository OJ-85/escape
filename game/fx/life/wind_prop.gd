class_name WindProp
extends RefCounted
## A crown leans with the travelling gust. Litter lifts, turns and falls back between gusts.

const BEND: Shader = preload("res://game/fx/life/crown.gdshader")
const LOOSE: Array[String] = ["leaves", "leaves_small", "papers"]

var brush: bool
var sprite: Sprite2D
var centre: Vector2
var _turn: float
var _home: Vector2
var _phase: float
var _height: float
var _bare: bool
var _loose: bool
var _reach: float
var _radius: float
var _mesh: QuadMesh
var _material: ShaderMaterial
var _push: float = 0.0


func _init(target: Sprite2D, kind: String, mesh: QuadMesh) -> void:
	_mesh = mesh
	sprite = target
	centre = sprite.global_position
	_home = sprite.position
	_turn = sprite.rotation
	_phase = float(hash(centre) % 628) / 100.0
	_radius = sprite.texture.get_width() * Units.ART_SCALE * 0.5
	brush = kind in ["bush", "hedge"]
	_bare = kind == "tree_dead"
	_loose = kind in LOOSE
	_height = 0.35 if brush else (0.52 if _bare else 1.0)
	_reach = _radius if kind == "hedge" else 0.0


func in_view(view: Rect2, level: Layers.Level, sight: SightField) -> bool:
	return (
		view.grow(_radius).has_point(centre)
		and (sight == null or (sight.covers(centre, level) and sight.reaches(centre)))
	)


func sway(seconds: float, wind: Vector2, strength: float, storm: float) -> void:
	var time := seconds - centre.dot(wind) / Units.m(5.0)
	var gust := 0.50 + 0.36 * sin(time * 2.2) + 0.14 * sin(time * 4.3 + _phase)
	var side := 0.22 * sin(time * 2.7 + _phase)
	if _loose:
		var lift := smoothstep(0.48 - 0.3 * storm, 1.0, gust)
		sprite.position = _home + strength * lift * (wind + wind.orthogonal() * side)
		sprite.rotation = _turn + lift * (0.24 + storm * 0.46) * sin(time * 3.2 + _phase)
		return
	if _material == null:
		_raise_crown()
	var bend := strength * _height * (wind * gust + wind.orthogonal() * side)
	_material.set_shader_parameter(&"bend", bend.rotated(-_turn) / Units.ART_SCALE)


func part_around(
	people: Array[Node2D], level: Layers.Level, delta: float, tuning: TuningTable
) -> void:
	var nearest := INF
	var at := Vector2.ZERO
	for actor: Node2D in people:
		var local := (actor.global_position - centre).rotated(-_turn)
		var offset := Vector2(maxf(0.0, absf(local.x) - _reach), local.y)
		if offset.length_squared() < nearest and LevelBody.level_of(actor) == level:
			at = local
			nearest = offset.length_squared()
	var target := 0.0
	if nearest < INF:
		var contact := Units.m(tuning.number("contact_m"))
		target = 1.0 - smoothstep(contact * 0.6, contact + Units.m(0.42), sqrt(nearest))
		if target > 0.0:
			_material.set_shader_parameter(&"contact", at / Units.ART_SCALE)
	if target == _push:
		return
	_push = move_toward(_push, target, delta * (9.0 if target > _push else 3.0))
	_material.set_shader_parameter(
		&"part", _push * Units.m(tuning.number("part_m")) / Units.ART_SCALE
	)


func _raise_crown() -> void:
	var crown := MeshInstance2D.new()
	crown.mesh = _mesh
	crown.texture = sprite.texture
	crown.light_mask = sprite.light_mask
	_material = ShaderMaterial.new()
	_material.shader = BEND
	_material.set_shader_parameter(&"bare", _bare)
	crown.material = _material
	sprite.texture = null
	sprite.add_child(crown)
