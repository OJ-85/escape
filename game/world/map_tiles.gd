class_name MapTiles
extends RefCounted
## Tile sets for map chunks, built from asset IDs. One is shared by all locations of a region.
##
## A plain name such as "wall" is `tile.<region>.wall` when that asset exists, and otherwise
## `tile.world.wall`, so a region gets its own look by adding art.

const PIXELS: int = 128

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


## The tile set's source for a tile name. Each source holds a single tile.
func source(tile: String) -> int:
	if not _sources.has(tile):
		var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
		atlas.texture = Assets.texture(asset_id(tile))
		atlas.texture_region_size = Vector2i(PIXELS, PIXELS)
		atlas.create_tile(Vector2i.ZERO)
		_sources[tile] = tile_set.add_source(atlas)
	return _sources[tile]


func asset_id(tile: String) -> StringName:
	if tile.contains("."):
		return StringName(tile)
	var own: StringName = StringName("tile.%s.%s" % [_region, tile])
	return own if Assets.has(own) else StringName("tile.world.%s" % tile)
