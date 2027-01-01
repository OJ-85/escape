class_name MapTiles
extends RefCounted
## Tile sets for map chunks, built from asset IDs. One is shared by all locations of a region.
##
## A plain name such as "wall" is `tile.<region>.wall` when that asset exists, and otherwise
## `tile.world.wall`, so a region gets its own look by adding art. The same goes for the shared
## tiles by their whole ID: `tile.world.concrete` is the pavement of the region it lies in.

const PIXELS: int = 128
const SHARED: String = "tile.world."

static var _of_region: Dictionary[String, MapTiles] = {}

# Each painted sheet serves all the regions which use the same material.
static var _sheets: Dictionary[StringName, CanvasTexture] = {}

var tile_set: TileSet = TileSet.new()

var _region: String = ""
var _cuts: Dictionary[int, int] = {}
var _sources: Dictionary[String, int] = {}


static func of(region: String) -> MapTiles:
	if not _of_region.has(region):
		_of_region[region] = MapTiles.new(region)
	return _of_region[region]


func _init(region: String) -> void:
	_region = region
	tile_set.tile_size = Vector2i(PIXELS, PIXELS)


## The tile set's source for a tile name. A picture larger than a cell is cut into pieces.
func source(tile: String) -> int:
	if not _sources.has(tile):
		var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
		var id: StringName = asset_id(tile)
		var cuts: PackedStringArray = variants(id)
		if cuts.size() > 1 and DisplayServer.get_name() != "headless":
			if not _sheets.has(id):
				load_cuts(id)
			atlas.texture = _sheets[id]
		else:
			atlas.texture = Assets.texture(id)
		atlas.texture_region_size = Vector2i(PIXELS, PIXELS)
		# Padding copies normal maps cell by cell at the picture's scale. Ours are half that size,
		# so most cells would lose theirs and stay dark. Neighbouring pieces join without it.
		atlas.use_texture_padding = false
		var size: Vector2i = atlas.get_atlas_grid_size()
		for index: int in size.x * size.y:
			atlas.create_tile(Vector2i(index % size.x, floori(float(index) / size.x)))
		_sources[tile] = tile_set.add_source(atlas)
		if _sheets.has(id):
			_cuts[_sources[tile]] = cuts.size()
	return _sources[tile]


## Which piece of a source belongs in a cell of the location, so that large pictures repeat
## without a seam, across chunks as well.
func piece(source_id: int, cell: Vector2i) -> Vector2i:
	var atlas: TileSetAtlasSource = tile_set.get_source(source_id) as TileSetAtlasSource
	var grid: Vector2i = atlas.get_atlas_grid_size()
	return pick_piece(grid, _cuts.get(source_id, 1), cell, Rng.run_seed)


## Hash the four-metre square, never the chunk or the order it came into view.
static func pick_piece(grid: Vector2i, count: int, cell: Vector2i, run_seed: int) -> Vector2i:
	@warning_ignore("integer_division")
	var size: Vector2i = Vector2i(grid.x, grid.y / count)
	var piece_at: Vector2i = Vector2i(posmod(cell.x, size.x), posmod(cell.y, size.y))
	if count > 1:
		@warning_ignore("integer_division")
		var block: Vector2i = (cell - piece_at) / size
		var cut: int = posmod(hash(Vector3i(block.x, block.y, hash(run_seed))), count)
		piece_at.y += cut * size.y
	return piece_at


static func variants(id: StringName) -> PackedStringArray:
	var cuts: PackedStringArray = [String(id)]
	for suffix: String in ["_b", "_c"]:
		var other: String = String(id) + suffix
		if not Assets.has(StringName(other)):
			break
		cuts.append(other)
	return cuts


## Share the same read with the region's ground texture array. Retain only the joined
## sheet after the upload, since the originals can be several MB apiece.
static func load_cuts(id: StringName) -> Array[CanvasTexture]:
	var pictures: Array[CanvasTexture] = []
	for cut: String in variants(id):
		pictures.append(Assets.texture(StringName(cut)) as CanvasTexture)
	if pictures.size() > 1 and not _sheets.has(id):
		_sheets[id] = _join(pictures)
	return pictures


## TileMapLayer takes a single atlas for a source. Stack matching cuts vertically once
## at stock time so all three maps follow the same UVs without a material per cell.
static func _join(cuts: Array[CanvasTexture]) -> CanvasTexture:
	var colours: Array[Texture2D] = []
	var slopes: Array[Texture2D] = []
	var shine: Array[Texture2D] = []
	var result: CanvasTexture = CanvasTexture.new()
	for cut: CanvasTexture in cuts:
		colours.append(cut.diffuse_texture)
		slopes.append(cut.normal_texture)
		shine.append(cut.specular_texture)
		result.specular_shininess = cut.specular_shininess
		result.texture_filter = cut.texture_filter
		result.texture_repeat = cut.texture_repeat
	result.diffuse_texture = _strip(colours)
	result.normal_texture = _strip(slopes)
	result.specular_texture = _strip(shine, Image.FORMAT_L8)
	return result


static func _strip(layers: Array[Texture2D], format: Image.Format = Image.FORMAT_RGB8) -> Texture2D:
	var width: int = layers[0].get_width()
	var height: int = layers[0].get_height()
	var strip: Image = Image.create_empty(width, height * layers.size(), false, format)
	for i: int in layers.size():
		var image: Image = layers[i].get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(format)
		strip.blit_rect(image, Rect2i(0, 0, width, height), Vector2i(0, height * i))
	strip.generate_mipmaps()
	return ImageTexture.create_from_image(strip)


func asset_id(tile: String) -> StringName:
	var short: String = tile.trim_prefix(SHARED)
	if short.contains("."):
		return StringName(tile)
	var own: StringName = StringName("tile.%s.%s" % [_region, short])
	return own if Assets.has(own) else StringName(SHARED + short)
