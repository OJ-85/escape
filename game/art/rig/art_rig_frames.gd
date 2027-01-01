class_name ArtRigFrames
extends RefCounted
## A rig owns only the textures it has used in this region. Godot shares them across
## instances and drops them when the last actor in the region leaves the tree.

const PARTS: Array[String] = ["legs", "body", "head"]
const FADE: float = 0.1
var half: bool = OS.has_feature("web"):
	set(value):
		if half != value:
			half = value
			_forget_sheets()
var active: bool = false
var _body: Node2D
var _def: ArtRigDef
var _puppet: Array[Sprite2D] = []
var _original: Dictionary[Sprite2D, Color] = {}
var _layers: Array[Sprite2D] = []
var _sheets: Array[StringName] = [&"", &"", &""]
var _ghosts: Array[Sprite2D] = []
var _looks: Dictionary = {}
var _textures: Dictionary[StringName, Texture2D] = {}
var _sockets: Dictionary[StringName, Node2D] = {}
var _from: Dictionary[StringName, Transform2D] = {}
var _animation: StringName = &""
var _legs: StringName = &""
var _weight: float = 1.0
var _elapsed: float = FADE
var _index: int = -1
var _leg_index: int = -1
var _upper: Dictionary = {}
var _lower: Dictionary = {}
var _heading: float = 0.0
var _push: Vector2 = Vector2.ZERO


func _init(body: Node2D, definition: ArtRigDef) -> void:
	_body = body
	_def = definition
	for node: Node in body.get_children():
		if node is Sprite2D:
			_puppet.append(node as Sprite2D)
	for part: String in PARTS:
		_ghosts.append(_layer("Old" + part))
		_layers.append(_layer(part))


func _layer(label: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = label
	sprite.centered = false
	sprite.region_enabled = true
	sprite.visible = false
	_body.add_child(sprite)
	return sprite


func dress(looks: Dictionary, lighting: ShaderMaterial = null) -> void:
	_looks = looks.duplicate()
	if lighting != null and _def.wardrobe != null:
		for i: int in PARTS.size():
			var layer := PARTS[i]
			var look: String = looks.get(layer, "")
			_looks[layer] = _def.wardrobe.sheet(look)
			var cloth := _def.wardrobe.material(look, lighting)
			_layers[i].material = cloth
			_ghosts[i].material = cloth
	_forget_sheets()


func _forget_sheets() -> void:
	_textures.clear()
	_sheets.fill(&"")
	_index = -1
	_leg_index = -1


func puppet() -> void:
	if active:
		for sprite: Sprite2D in _puppet:
			sprite.self_modulate = _original[sprite]
		for sprite: Sprite2D in _layers + _ghosts:
			sprite.visible = false
		_animation = &""
		_index = -1
		active = false


func follow(key: StringName, node: Node2D) -> void:
	if not _sockets.has(key):
		_sockets[key] = node
		if active:
			_place(key, node)


func _place(key: StringName, node: Node2D) -> void:
	var leg: bool = key in [&"foot_l", &"foot_r", &"leg_l", &"leg_r", &"knee_l", &"knee_r"]
	var source: Dictionary = _lower if leg else _upper
	var alias: StringName = {&"leg_l": &"foot_l", &"leg_r": &"foot_r", &"pack": &"back"}.get(
		key, key
	)
	if not source.has(alias):
		return
	var point: Array = source[alias]
	var pos := Vector2(Units.m(point[0] as float), Units.m(point[1] as float))
	var angle: float = point[2]
	if leg:
		pos = pos.rotated(_heading)
		angle += _heading
	else:
		pos += _push
	var target := Transform2D(angle, pos)
	if _weight < 1 and _from.has(key):
		target = _from[key].interpolate_with(target, _weight)
	node.position = target.origin
	node.rotation = target.get_rotation()
	if key in [&"hand_l", &"hand_r"] and node.get_child_count() > 0:
		var torso: Array = source.get("torso", [0, 0, 0, 0])
		var front: bool = (point[3] as float) >= (torso[3] as float) or pos.x > Units.m(0.25)
		if front != (node.get_index() > _layers[1].get_index()):
			_body.move_child(node, -1 if front else 0)


func _set_layer(index: int, clip: StringName, frame: Dictionary) -> void:
	var sprite: Sprite2D = _layers[index]
	var part: String = PARTS[index]
	if not frame.has(part):
		sprite.hide()
		return
	if not sprite.visible:
		sprite.show()
	var k: float = 0.5 if half else 1.0
	# All cells in one layer of a clip share their atlas. Resolve the outfit
	# and texture only on a cut, a wardrobe change or a change of resolution.
	if _sheets[index] != clip:
		var id := _def.sheet_id(clip, part, _looks.get(part, "") as String, half)
		if not _textures.has(id):
			_textures[id] = Assets.texture(id)
		sprite.texture = _textures[id]
		sprite.scale = Vector2.ONE * Units.ART_SCALE / k
		_sheets[index] = clip
	var cell: Array = frame[part]
	sprite.region_rect = Rect2(Vector2(cell[0], cell[1]) * k, Vector2(cell[2], cell[3]) * k)
	sprite.offset = Vector2(cell[4], cell[5]) * k


func _transition() -> void:
	if not active:
		active = true
		for sprite: Sprite2D in _puppet:
			# Keep the selected wardrobe and any children attached to these sockets.
			_original[sprite] = sprite.self_modulate
			sprite.self_modulate.a = 0.0
		for layer: Sprite2D in _layers:
			layer.modulate.a = 1.0
		_weight = 1.0
		return
	_weight = 0.0
	_elapsed = 0.0
	for key: StringName in _sockets:
		var node: Node2D = _sockets[key]
		_from[key] = Transform2D(node.rotation, node.position)
	for i: int in PARTS.size():
		var previous: Sprite2D = _ghosts[i]
		var sprite: Sprite2D = _layers[i]
		previous.visible = sprite.visible
		previous.texture = sprite.texture
		previous.region_rect = sprite.region_rect
		previous.offset = sprite.offset
		previous.transform = sprite.transform


static func sample(clip: Dictionary, share: float) -> int:
	var count: int = clip["frames"].size()
	if clip["mode"] in ["gait", "loop"]:
		return roundi(share * count) % count
	var current := roundi(clampf(share, 0, 1) * (count - 1))
	# Do not expose the contact frame early on a long or interrupted wind-up.
	var strike: float = clip["strike"]
	if strike > 0 and share < strike:
		return mini(current, maxi(0, roundi(strike * (count - 1)) - 1))
	return current


func display(
	upper: StringName,
	time: float,
	lower: StringName,
	phase: float,
	heading: float,
	push: Vector2,
	delta: float
) -> void:
	var change := upper != _animation or lower != _legs
	if change:
		_transition()
		_animation = upper
		_legs = lower
	var top: Dictionary = _def.baked[upper]
	var bottom: Dictionary = _def.baked[lower]
	var a := sample(top, time)
	var b := a if upper == lower and time == phase else sample(bottom, phase)
	if _weight < 1.0:
		# A cut can land anywhere between two draws. Sample the first interval at
		# its midpoint and ease both ends so the sockets do not snap on the cut.
		_elapsed += delta * (0.5 if change and delta < FADE else 1.0)
		var u := clampf(_elapsed / FADE, 0.0, 1.0)
		_weight = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
		for i: int in PARTS.size():
			_layers[i].modulate.a = _weight
			_ghosts[i].modulate.a = 1.0 - _weight
			if _weight == 1:
				_ghosts[i].hide()
	elif not change and a == _index and b == _leg_index and _heading == heading and _push == push:
		return
	if change or b != _leg_index:
		_leg_index = b
		_lower = bottom["sockets"][b]
		_set_layer(0, lower, bottom["frames"][b])
	if change or a != _index:
		_index = a
		_upper = top["sockets"][a]
		_set_layer(1, upper, top["frames"][a])
		_set_layer(2, upper, top["frames"][a])
	_heading = heading
	_push = push
	_layers[0].rotation = heading
	_layers[1].position = push
	_layers[2].position = push
	for key: StringName in _sockets:
		_place(key, _sockets[key])
