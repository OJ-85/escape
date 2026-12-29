class_name WeatherCover
extends RefCounted
## Where there is a roof overhead: a small picture around the camera with one pixel per metre,
## white under a roof. Rooms are cut from whole metres, so this is exact.

const SIDE: int = 128
## The picture moves in steps, so that walking does not redraw it all the time.
const STEP: int = 16

var texture: ImageTexture = null
## The metre that the first pixel stands for.
var corner_m: Vector2 = Vector2.ZERO

var _image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_L8)
var _shown: Array = []


func _init() -> void:
	texture = ImageTexture.create_from_image(_image)


func follow(tree: SceneTree, centre: Vector2, level: Layers.Level) -> void:
	var middle: Vector2 = (centre / Units.PER_METRE / STEP).round() * STEP
	corner_m = middle - Vector2.ONE * SIDE / 2.0
	var area: Rect2i = Rect2i(Vector2i(corner_m), Vector2i.ONE * SIDE)
	var roofs: Array[Rect2i] = []
	for node: Node in tree.get_nodes_in_group(InteriorShade.GROUP):
		var room: InteriorShade = node as InteriorShade
		if room.level == level:
			var size: Vector2 = room.size / Units.PER_METRE
			var place: Vector2 = room.global_position / Units.PER_METRE - size / 2.0
			var roof: Rect2i = Rect2i(Vector2i(place.round()), Vector2i(size.round()))
			if roof.intersects(area):
				roofs.append(roof)
	var wanted: Array = [area.position, roofs]
	if wanted == _shown:
		return
	_shown = wanted
	_image.fill(Color.BLACK)
	for roof: Rect2i in roofs:
		_image.fill_rect(Rect2i(roof.position - area.position, roof.size), Color.WHITE)
	texture.update(_image)


func is_covered(point: Vector2) -> bool:
	var pixel: Vector2i = Vector2i((point / Units.PER_METRE - corner_m).floor())
	if not Rect2i(Vector2i.ZERO, _image.get_size()).has_point(pixel):
		return false
	return _image.get_pixelv(pixel).r > 0.5
