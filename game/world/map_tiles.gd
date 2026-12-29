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

var tile_set: TileSet = TileSet.new()

var _region: String = ""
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
		atlas.texture = Assets.texture(asset_id(tile))
		atlas.texture_region_size = Vector2i(PIXELS, PIXELS)
		# Padding copies normal maps cell by cell at the picture's scale. Ours are half that size,
		# so most cells would lose theirs and stay dark. Neighbouring pieces join without it.
		atlas.use_texture_padding = false
		var size: Vector2i = atlas.get_atlas_grid_size()
		for index: int in size.x * size.y:
			atlas.create_tile(Vector2i(index % size.x, floori(float(index) / size.x)))
		_sources[tile] = tile_set.add_source(atlas)
	return _sources[tile]


## Which piece of a source belongs in a cell of the location, so that large pictures repeat
## without a seam, across chunks as well.
func piece(source_id: int, cell: Vector2i) -> Vector2i:
	var atlas: TileSetAtlasSource = tile_set.get_source(source_id) as TileSetAtlasSource
	return cell % atlas.get_atlas_grid_size()


func asset_id(tile: String) -> StringName:
	var short: String = tile.trim_prefix(SHARED)
	if short.contains("."):
		return StringName(tile)
	var own: StringName = StringName("tile.%s.%s" % [_region, short])
	return own if Assets.has(own) else StringName(SHARED + short)
