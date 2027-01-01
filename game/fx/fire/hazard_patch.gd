class_name HazardPatch
extends MeshInstance2D
## A fan of triangles, clipped by the same solid bodies that shelter a victim.
## A single surface keeps each layer of smoke, flame and foam inside the outline.

enum Kind { PETROL, FLARE, UV, GAS, ACID, BLAST }

const FLOW: Shader = preload("res://game/fx/fire/hazard.gdshader")
const SPOKES := 96
const BLAST_SECONDS := 0.78

var kind: Kind
var reach: float
var rim := PackedVector2Array()
var _level: Layers.Level
var _limit: float
var _age := 0.0
var _check := 0.0
var _hazard: InfectedHazard
var _paint := ShaderMaterial.new()


static func flash(near: Node2D, at: Vector2, level: Layers.Level, radius_m: float) -> void:
	var world := WorldRoot.current(near.get_tree())
	if world == null:
		return
	var wave := HazardPatch.new(Kind.BLAST, radius_m, level)
	wave.position = at
	world.level_container(level).add_child(wave)


func _init(effect: Kind, size_m: float, level: Layers.Level) -> void:
	kind = effect
	_limit = Units.m(size_m)
	reach = _limit
	_level = level
	light_mask = Layers.light_bit(level)
	z_index = 12 if kind in [Kind.BLAST, Kind.GAS] else -7
	_paint.shader = FLOW
	_paint.set_shader_parameter(&"kind", kind)
	_paint.set_shader_parameter(&"puff", Assets.texture(&"sprite.fx.particle_soft"))
	_paint.set_shader_parameter(&"flashes", AccessFlash.amount())
	material = _paint


func _ready() -> void:
	_hazard = get_parent() as InfectedHazard
	_paint.set_shader_parameter(&"seed_offset", float(hash(global_position) % 300) / 9.3)
	if kind in [Kind.PETROL, Kind.FLARE, Kind.ACID]:
		add_child(HazardFumes.new(kind, minf(_limit, 48.), _level))
	_update_reach()
	_clip()


func _physics_process(delta: float) -> void:
	_age += delta
	if kind == Kind.BLAST and _age >= BLAST_SECONDS:
		queue_free()
		return
	_update_reach()
	_check -= delta
	# A swinging door can uncover fresh ground. An explosion is instantaneous.
	if _check <= 0.0 and kind != Kind.BLAST:
		_clip()


func _update_reach() -> void:
	if _hazard != null:
		reach = Units.m(_hazard.reach_m())
	_paint.set_shader_parameter(&"radius", reach)
	_paint.set_shader_parameter(&"seconds", _age)


func _clip() -> void:
	_check = 0.1
	var boundary := PackedVector2Array()
	var centre := global_position
	var query := PhysicsRayQueryParameters2D.create(
		centre, centre, Layers.bit(Layers.Category.SOLID, _level)
	)
	var space := get_world_2d().direct_space_state
	for i: int in SPOKES:
		var ray := Vector2.from_angle(i * TAU / SPOKES) * _limit
		query.to = centre + ray
		var wall := space.intersect_ray(query)
		boundary.append((wall["position"] as Vector2) - centre if not wall.is_empty() else ray)
	if rim == boundary:
		return
	rim = boundary
	var vertices := rim.duplicate()
	vertices.append(Vector2.ZERO)
	var weights := PackedVector2Array()
	weights.resize(SPOKES + 1)
	weights.fill(Vector2.RIGHT)
	weights[SPOKES] = Vector2.ZERO
	var triangles := PackedInt32Array()
	for i: int in SPOKES:
		triangles.append_array(PackedInt32Array([SPOKES, i, (i + 1) % SPOKES]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = weights
	arrays[Mesh.ARRAY_INDEX] = triangles
	var sheet := ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = sheet
