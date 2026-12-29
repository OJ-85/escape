class_name UnseenMask
extends RefCounted
## Which cells around the viewer belong to a room and were never seen: a small picture with one
## pixel per metre, white where the roof hides them. Marks what the viewer sees as it goes.

const SIDE: int = 96
## The picture moves in steps, so that walking does not redraw it all the time.
const STEP: int = 16
## Each new cell costs a measurement of light, so a hall is taken in over a few looks.
const CELLS_PER_LOOK: int = 60

var texture: ImageTexture = null
## The metre that the first pixel stands for.
var corner_m: Vector2 = Vector2.ZERO

var _image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_L8)
var _drawn: Array = []


func _init() -> void:
	texture = ImageTexture.create_from_image(_image)


func look(system: SensesSystem, field: SightField) -> void:
	var rooms: Array[InteriorShade] = []
	for node: Node in system.get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var room: InteriorShade = node as InteriorShade
		if room.level == field.level:
			rooms.append(room)
	var has_seen: bool = _mark(system, field, rooms)
	var middle: Vector2 = (field.origin / Units.PER_METRE / STEP).round() * STEP
	corner_m = middle - Vector2.ONE * SIDE / 2.0
	var wanted: Array = [corner_m, field.level, rooms]
	if has_seen or wanted != _drawn:
		_drawn = wanted
		_draw(rooms)


func is_hidden(point: Vector2) -> bool:
	var pixel: Vector2i = Vector2i((point / Units.PER_METRE - corner_m).floor())
	var area: Rect2i = Rect2i(Vector2i.ZERO, _image.get_size())
	return area.has_point(pixel) and _image.get_pixelv(pixel).r > 0.5


func _mark(system: SensesSystem, field: SightField, rooms: Array[InteriorShade]) -> bool:
	var seen: SeenRooms = SeenRooms.current()
	var left: int = CELLS_PER_LOOK
	var has_seen: bool = false
	var reach: Rect2 = Rect2(field.origin, Vector2.ZERO).grow(field.full_range)
	for room: InteriorShade in rooms:
		var area: Rect2 = room.area()
		if not area.intersects(reach):
			continue
		var size: Vector2i = room.cells()
		var near: Rect2 = area.intersection(reach)
		var first: Vector2i = Vector2i(((near.position - area.position) / Units.PER_METRE).floor())
		var last: Vector2i = Vector2i(((near.end - area.position) / Units.PER_METRE).ceil())
		for y: int in range(first.y, mini(last.y, size.y)):
			for x: int in range(first.x, mini(last.x, size.x)):
				var cell: Vector2i = Vector2i(x, y)
				if left <= 0 or seen.sees(room.id, size, cell):
					continue
				var at: Vector2 = (
					area.position + (Vector2(cell) + Vector2.ONE * 0.5) * Units.PER_METRE
				)
				if not field.reaches(at):
					continue
				left -= 1
				var exposure: float = system.light_at(at, field.level).x
				if (
					field.origin.distance_to(at)
					<= maxf(field.range_for(exposure), field.near_radius)
				):
					seen.see(room.id, size, cell)
					has_seen = true
	return has_seen


func _draw(rooms: Array[InteriorShade]) -> void:
	var seen: SeenRooms = SeenRooms.current()
	var corner: Vector2i = Vector2i(corner_m)
	var whole: Rect2i = Rect2i(corner, Vector2i.ONE * SIDE)
	_image.fill(Color.BLACK)
	for room: InteriorShade in rooms:
		var place: Vector2i = Vector2i((room.area().position / Units.PER_METRE).round())
		var size: Vector2i = room.cells()
		if not Rect2i(place, size).intersects(whole):
			continue
		for y: int in size.y:
			for x: int in size.x:
				var pixel: Vector2i = place + Vector2i(x, y)
				if whole.has_point(pixel) and not seen.sees(room.id, size, Vector2i(x, y)):
					_image.set_pixelv(pixel - corner, Color.WHITE)
	texture.update(_image)
