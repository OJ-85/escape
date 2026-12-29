class_name WeatherCover
extends RefCounted
## Where there is a roof overhead: a small picture around the camera with one pixel per metre,
## red under a roof. Rooms are cut from whole metres, so this is exact. Green is ground on which
## no puddle stands, such as gravel.

const SIDE: int = 128
## The picture moves in steps, so that walking does not redraw it all the time.
const STEP: int = 16
## A region has hundreds of rooms, and new ones only come when the player travels.
const LOOK_AGAIN_MSEC: int = 250

var texture: ImageTexture = null
## The metre that the first pixel stands for.
var corner_m: Vector2 = Vector2.ZERO

var _image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RG8)
var _shown: Array = []
var _looked_at: Array = []
var _look_again_at: int = 0
## One picture per piece of map, made when it first comes near. Null when all of it holds water.
var _drains: Dictionary[MapPart, Image] = {}


func _init() -> void:
	texture = ImageTexture.create_from_image(_image)


func follow(tree: SceneTree, centre: Vector2, level: Layers.Level) -> void:
	var middle: Vector2 = (centre / Units.PER_METRE / STEP).round() * STEP
	corner_m = middle - Vector2.ONE * SIDE / 2.0
	var area: Rect2i = Rect2i(Vector2i(corner_m), Vector2i.ONE * SIDE)
	var place_and_level: Array = [area.position, level]
	if place_and_level == _looked_at and Time.get_ticks_msec() < _look_again_at:
		return
	_looked_at = place_and_level
	_look_again_at = Time.get_ticks_msec() + LOOK_AGAIN_MSEC
	var roofs: Array[Rect2i] = []
	for node: Node in tree.get_nodes_in_group(InteriorShade.GROUP):
		var room: InteriorShade = node as InteriorShade
		if room.level == level:
			var size: Vector2 = room.size / Units.PER_METRE
			var place: Vector2 = room.global_position / Units.PER_METRE - size / 2.0
			var roof: Rect2i = Rect2i(Vector2i(place.round()), Vector2i(size.round()))
			if roof.intersects(area):
				roofs.append(roof)
	var chunks: Array[MapChunk] = _chunks(tree, level)
	var wanted: Array = [area.position, roofs, chunks]
	if wanted == _shown:
		return
	_shown = wanted
	_image.fill(Color.BLACK)
	for chunk: MapChunk in chunks:
		var drains: Image = _drains_of(chunk)
		if drains != null:
			var place: Vector2i = Vector2i((chunk.global_position / Units.PER_METRE).round())
			_image.blit_rect(
				drains, Rect2i(Vector2i.ZERO, drains.get_size()), place - area.position
			)
	for roof: Rect2i in roofs:
		_image.fill_rect(Rect2i(roof.position - area.position, roof.size), Color.RED)
	texture.update(_image)


func is_covered(point: Vector2) -> bool:
	var pixel: Vector2i = Vector2i((point / Units.PER_METRE - corner_m).floor())
	if not Rect2i(Vector2i.ZERO, _image.get_size()).has_point(pixel):
		return false
	return _image.get_pixelv(pixel).r > 0.5


func _chunks(tree: SceneTree, level: Layers.Level) -> Array[MapChunk]:
	var streamer: WorldStreamer = WorldStreamer.current(tree)
	var found: Array[MapChunk] = []
	if streamer != null:
		found.assign(
			streamer.chunks().filter(
				func(chunk: MapChunk) -> bool: return chunk.part.level == level
			)
		)
	return found


func _drains_of(chunk: MapChunk) -> Image:
	var part: MapPart = chunk.part
	if _drains.has(part):
		return _drains[part]
	var swallowing: Array = Content.tuning(&"weather").table("puddles")["none_on"]
	var tiles: MapTiles = MapTiles.of(chunk.location.region())
	var dry: Array[bool] = []
	for tile: String in part.palette:
		dry.append(String(tiles.asset_id(tile)).get_slice(".", 2) in swallowing)
	_drains[part] = null
	if not dry.has(true):
		return null
	var side: int = MapPart.CELLS
	var image: Image = Image.create_empty(side, side, false, Image.FORMAT_RG8)
	for y: int in part.ground.size():
		for x: int in part.ground[y].length():
			var code: int = part.ground[y].unicode_at(x)
			if code != MapPart.NO_TILE and dry[code - MapPart.FIRST_TILE]:
				image.set_pixel(x, y, Color.GREEN)
	_drains[part] = image
	return image
