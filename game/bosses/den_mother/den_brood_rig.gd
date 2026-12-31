class_name DenBroodRig
extends ArtRig
## Small, pale, with the same egg clusters as the gym walls. No second Husk atlas.

var _eggs: Node2D
var _age: float = 0.0
var _birth: ArtRigAnimation
var _birth_pose := PackedVector3Array()
var _head: int
var _origin: Vector2
var _adult_size: Vector2


func _ready() -> void:
	super()
	var mother := Content.registry(&"rigs").get_def(&"rig.den_mother") as ArtRigDef
	_birth = mother.clips[&"brood_birth"]
	_birth_pose.resize(mother.targets.size())
	_head = mother.targets[&"head"]
	_eggs = Node2D.new()
	_body.add_child(_eggs)
	_eggs.draw.connect(_draw_cluster)
	_eggs.light_mask = _shadow.light_mask
	_origin = global_position
	_adult_size = _body.scale
	_emerge()


func become(who: String) -> void:
	super(who)
	_body.modulate = Color("d7bba2")
	if _film != null:
		_film.dress({"body": "gown", "head": "bald", "legs": "bare"}, _lit)


func _process(delta: float) -> void:
	super(delta)
	_eggs.light_mask = _shadow.light_mask
	if _age < _birth.seconds:
		_age += delta
		_emerge()


func _emerge() -> void:
	var t := minf(1, _age / _birth.seconds)
	_birth_pose.fill(Vector3.ZERO)
	_birth.add_to(_birth_pose, t, 1)
	var push := _birth_pose[_head]
	_body.scale = _adult_size * lerpf(.55, 1., smoothstep(0, .63, t))
	if _notifier.is_on_screen() and is_visible_in_tree() and not _action.begins_with("dead"):
		_body.position += Vector2(push.x, push.y) * (1.0 - t)
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / _birth.seconds, 0, 1)
	if t < 1:
		for i: int in 7:
			var at := to_local(_origin) + Vector2.from_angle(i * 2.4) * (6 + t * 9)
			draw_circle(at, (1 - t) * 6, Color("7c4031"))
			draw_circle(at, (1 - t) * 4, Color("c29f78"))


func _draw_cluster() -> void:
	for i: int in 3:
		var at := Vector2(-4 + i % 2, i * 4 - 4)
		_eggs.draw_circle(at, 2.8, Color("563332"))
		_eggs.draw_circle(at - Vector2(.5, .5), 1.9, Color("e4c49b"))
