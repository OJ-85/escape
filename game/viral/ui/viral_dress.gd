class_name ViralDress
extends RefCounted
## Dress the living player at the existing sockets. Hands can still hold things
## independently. The same sockets move with both film frames and joint poses.

var _rig: ArtRig
var _state: StringName
var _pieces: Array[Sprite2D] = []


func show_on(rig: ArtRig, state: StringName) -> void:
	if _state == state and (state == ViralLoad.CLEAN or (is_instance_valid(_rig) and rig == _rig)):
		return
	clear()
	_state = state
	if rig == null or state == ViralLoad.CLEAN or not rig.is_node_ready():
		return
	_rig = rig
	var hands := &"sprite.viral.gauntlet"
	match state:
		ViralLoad.KIN:
			hands = &"sprite.viral.knuckles"
		ViralLoad.TURNING, ViralLoad.LOST:
			hands = &"sprite.viral.claws"
			var hood := (
				&"sprite.viral.hood" if state == ViralLoad.TURNING else &"sprite.viral.split"
			)
			_attach(&"head", hood)
	_attach(&"hand_l", hands)
	_attach(&"hand_r", hands)


func clear() -> void:
	for piece: Sprite2D in _pieces:
		if is_instance_valid(piece):
			piece.hide()
			piece.queue_free()
	_pieces.clear()
	_rig = null
	_state = &""


func _attach(at: StringName, id: StringName) -> void:
	var socket := _rig.socket(at)
	var piece := Assets.sprite(id)
	var head := _rig.socket(&"head")
	piece.material = head.material
	piece.light_mask = head.light_mask
	# Head is itself a scaled sprite beneath the film. Hands are unscaled joints.
	if at == &"head":
		piece.scale /= head.scale
		piece.z_index = 1
	else:
		piece.flip_v = at == &"hand_l"
		piece.show_behind_parent = true
	socket.add_child(piece)
	_pieces.append(piece)
