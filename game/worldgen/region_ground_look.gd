class_name RegionGroundLook
extends RefCounted
## Draws the open ground of a region with one material, so that grass, dirt and roads meet along
## ragged edges and no crack comes back every four metres. It also covers the open ground inside
## the places, but not their floors and walls.
##
## The material reads two things: a picture with one pixel per cell, which says what lies there,
## and all ground textures stacked in one array.

enum Surface { SOIL, GRASS, WATER, STREET, SLABS }

const SHADER: Shader = preload("res://game/worldgen/region_ground.gdshader")
## Pictures per ground, so that the pixel can say 0 for "not mine".
const LARGEST: int = 24
## As in the shader.
const MOST_ROADS: int = 8
## As in the shader. More than LARGEST.
const BUILT: int = 32

## Floor cells are drawn by the level below, but leave a threshold on this side.
const FLOOR: int = 64
## Keep the order used by edge_paint in the shader.
const JOINS: Array[String] = [
	"tile.joins.tufts", "tile.joins.silt", "tile.joins.kerb", "tile.joins.gutter"
]

static var _stacks: Dictionary[String, Array] = {}


## Null without a screen, because then there are no pictures to read.
static func of(fill: RegionFill) -> Material:
	if DisplayServer.get_name() == "headless":
		return null
	var names: PackedStringArray = []
	var cells: Image = _picture(fill, names)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	var picture: ImageTexture = ImageTexture.create_from_image(cells)
	material.set_shader_parameter(&"cells", picture)
	material.set_shader_parameter(&"edges", picture)
	material.set_shader_parameter(&"size", Vector2(fill.size))
	material.set_shader_parameter(&"corner", fill.plan.def.corner() / Units.PER_METRE)
	material.set_shader_parameter(&"roads", _road_looks(fill.plan.def, names))
	var layers: PackedStringArray = []
	var surfaces: PackedVector3Array = _layout(names, layers)
	material.set_shader_parameter(&"surfaces", surfaces)
	material.set_shader_parameter(&"join_start", float(layers.size()))
	material.set_shader_parameter(&"salt", float(hash(Rng.run_seed) % 1024))
	layers.append_array(PackedStringArray(JOINS))
	var key: String = ",".join(layers)
	if not _stacks.has(key):
		_stacks.clear()
		# Keep each resource alive through both uploads. Loading it once per channel
		# otherwise decompresses every picture, normal and shine map twice.
		var tiles: Array[CanvasTexture] = []
		for asset: String in names:
			tiles.append_array(MapTiles.load_cuts(StringName(asset)))
		for join: String in JOINS:
			tiles.append(Assets.texture(StringName(join)) as CanvasTexture)
		_stacks[key] = [_stack(tiles, false), _stack(tiles, true)]
	material.set_shader_parameter(&"colours", _stacks[key][0])
	material.set_shader_parameter(&"slopes", _stacks[key][1])
	return material


## Keep the cell numbers stable as a material gains extra cuts.
static func _layout(names: PackedStringArray, layers: PackedStringArray) -> PackedVector3Array:
	var result: PackedVector3Array = []
	for id: String in names:
		var cuts: PackedStringArray = MapTiles.variants(StringName(id))
		result.append(Vector3(layers.size(), cuts.size(), _surface(id)))
		layers.append_array(cuts)
	result.resize(LARGEST)
	return result


static func _surface(id: String) -> Surface:
	match id.get_slice(".", 2):
		"grass", "forest", "fern", "corn", "stubble", "growth":
			return Surface.GRASS
		"water":
			return Surface.WATER
		"parking", "asphalt":
			return Surface.STREET
		"concrete", "edge":
			return Surface.SLABS
	return Surface.SOIL


## Red is the number of the ground plus one, and BUILT more for what people have built. Green is
## 1 where such ground meets no other, so that its edges are straight. Blue is how far the edge of
## a road is, and alpha the number of that road's look plus one.
static func _picture(fill: RegionFill, names: PackedStringArray) -> Image:
	var kinds: Dictionary = Content.tuning(&"worldgen").table("ground")
	var rough: Array = kinds["rough"]
	var built: Array = kinds["built"]
	var reds: PackedByteArray = []
	for asset: String in fill.paint_names:
		var is_drawn: bool = asset in fill.palette or asset in rough or asset in built
		if is_drawn and (names.has(asset) or names.size() < LARGEST):
			if not names.has(asset):
				names.append(asset)
			reds.append(names.find(asset) + 1 + (BUILT if asset in built else 0))
		elif asset.get_slice(".", 2).begins_with("floor"):
			reds.append(FLOOR)
		else:
			reds.append(0)
	var drawing: RegionDrawing = fill.plan.drawing
	var looks: PackedByteArray = []
	if drawing != null:
		for road: Dictionary in drawing.roads:
			looks.append(
				fill.plan.def.drawn["roads"].keys().find(String(road["kind"] as StringName)) + 1
			)
	var data: PackedByteArray = []
	data.resize(fill.paint.size() * 4)
	for index: int in fill.paint.size():
		var ground: int = fill.paint[index]
		if ground != RegionFill.NO_TILE:
			data[index * 4] = reds[ground]
		if drawing != null and drawing.beside[index] != RegionDrawing.NO_ROAD:
			var edge: float = drawing.edge_of[index] / RegionDrawing.FAR * 0.5 + 0.5
			data[index * 4 + 2] = roundi(clampf(edge, 0.0, 1.0) * 255.0)
			var kind: int = fill.cells[index]
			var is_place: bool = (
				kind == RegionFill.Cell.PLACE_OPEN or kind == RegionFill.Cell.PLACE_SHUT
			)
			data[index * 4 + 3] = 0 if is_place else looks[drawing.beside[index]]
		else:
			data[index * 4 + 2] = 255
	_mark_built(data, fill.size)
	return Image.create_from_data(fill.size.x, fill.size.y, false, Image.FORMAT_RGBA8, data)


## Per corner of four cells, and noted with the first of them.
static func _mark_built(data: PackedByteArray, size: Vector2i) -> void:
	var wide: int = size.x * 4
	for y: int in size.y - 1:
		for at: int in range(y * wide, (y + 1) * wide - 4, 4):
			if (
				(data[at] >= BUILT or data[at] == 0)
				and (data[at + 4] >= BUILT or data[at + 4] == 0)
				and (data[at + wide] >= BUILT or data[at + wide] == 0)
				and (data[at + wide + 4] >= BUILT or data[at + wide + 4] == 0)
			):
				data[at + 1] = 255


## For each kind of road: the number of its ground, that of its pavement, how wide the pavement
## is, and 1 when its edge was built.
static func _road_looks(def: RegionDef, names: PackedStringArray) -> PackedVector4Array:
	var built: Array = Content.tuning(&"worldgen").table("ground")["built"]
	var result: PackedVector4Array = []
	var kinds: Dictionary = def.drawn.get("roads", {})
	for kind: String in kinds:
		var look: Dictionary = kinds[kind]
		var tile: String = look["tile"]
		var verge: String = look.get("verge_tile", tile)
		result.append(
			Vector4(
				names.find(tile),
				names.find(verge),
				look.get("verge", 0.0) as float,
				1.0 if verge in built else 0.0
			)
		)
	result.resize(MOST_ROADS)
	return result


static func _stack(tiles: Array[CanvasTexture], is_slope: bool) -> Texture2DArray:
	var images: Array[Image] = []
	for lit: CanvasTexture in tiles:
		var image: Image = (lit.normal_texture if is_slope else lit.diffuse_texture).get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGB8)
		if not images.is_empty() and image.get_size() != images[0].get_size():
			image.resize(images[0].get_width(), images[0].get_height())
		if not image.has_mipmaps():
			image.generate_mipmaps()
		images.append(image)
	var stack: Texture2DArray = Texture2DArray.new()
	stack.create_from_images(images)
	return stack
