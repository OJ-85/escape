class_name RegionDef
extends ContentDef
## A region as written in content/regions: which places it has and the rules for laying them
## out. RegionGenerator turns it into a RegionPlan. The schema describes every field.
##
## A region is a grid of square blocks with roads between and around them. Everything here
## counts cells from the north-west corner of the region. A region with `drawn` has a
## RegionDrawing instead of the grid, and blocks are only a way to measure distances and to count
## infected.

## Ground outside the outer road, so that the camera never shows an empty world.
const MARGIN: int = 20
const SANDBOX_FOLDER: String = "res://content/regions/_sandbox"
const SCHEMA: String = "res://content/regions/_schema/schema.json"

static var _sandbox: Dictionary[StringName, RegionDef] = {}

var name_key: StringName = &""
## Raise it when the ground plan changes, so that saved runs are moved to the new one.
var layout: int = 1
var origin_m: Vector2 = Vector2.ZERO
var blocks: Vector2i = Vector2i.ONE
var block_cells: int = 0
var road_cells: int = 0
var start: StringName = &""
var landmarks: Array[Dictionary] = []
var sites: Dictionary = {}
var crossings: Array[Dictionary] = []
var ground: Dictionary = {}
var roads: Dictionary = {}
var yards: Array[Dictionary] = []
var population: Dictionary = {}
## How to use the drawn ground plans, or empty when the region is a grid of streets.
var drawn: Dictionary = {}
## The ways between the roofs, or empty when each roof is on its own.
var roofways: Dictionary = {}


func _loaded() -> void:
	var tiles: MapTiles = MapTiles.of(String(id).get_slice(".", 1))
	for part: Variant in [ground, yards, drawn]:
		_use_own_ground(part, tiles)


## The shared grounds in the rules become those of the region, wherever it has its own.
func _use_own_ground(rules: Variant, tiles: MapTiles) -> void:
	var is_table: bool = rules is Dictionary
	var keys: Array = (rules as Dictionary).keys() if is_table else range(rules.size())
	for key: Variant in keys:
		var value: Variant = rules[key]
		if value is Dictionary or value is Array:
			_use_own_ground(value, tiles)
		elif value is String and (value as String).begins_with(MapTiles.SHARED):
			rules[key] = String(tiles.asset_id(value as String))
		# A condition names what turns into what.
		if is_table and (key as String).begins_with(MapTiles.SHARED):
			var own: String = String(tiles.asset_id(key as String))
			if own != key:
				rules[own] = rules[key]
				(rules as Dictionary).erase(key)


## Like Content, but also knows the test regions, whose IDs start with `region.sandbox.`.
static func find(region_id: StringName) -> RegionDef:
	var registry: ContentRegistry = Content.registry(&"regions")
	if registry.has(region_id):
		return registry.get_def(region_id) as RegionDef
	if not _sandbox.has(region_id):
		var def: RegionDef = _read(_sandbox_file(region_id))
		if def == null or def.id != region_id:
			push_error("Unknown region: %s" % region_id)
			return null
		_sandbox[region_id] = def
	return _sandbox[region_id]


## False for a region that has not been built yet, such as the far end of a new crossing.
static func exists(region_id: StringName) -> bool:
	var is_shipped: bool = Content.registry(&"regions").has(region_id)
	return is_shipped or FileAccess.file_exists(_sandbox_file(region_id))


## Distance from one block to the next.
func pitch() -> int:
	return block_cells + road_cells


func size_cells() -> Vector2i:
	return Vector2i.ONE * (2 * MARGIN + road_cells) + blocks * pitch()


## The part that can be walked on, from the outer edge of the outer roads.
func inner() -> Rect2i:
	return Rect2i(Vector2i.ZERO, size_cells()).grow(-MARGIN)


## Where its north-west corner lies in the world.
func corner() -> Vector2:
	return origin_m * Units.PER_METRE


func bounds() -> Rect2:
	return Rect2(corner(), Vector2(size_cells()) * Units.PER_METRE)


## The cells of a group of blocks, with the roads between them but not those around them.
func block_area(group: Rect2i) -> Rect2i:
	return Rect2i(
		Vector2i.ONE * (MARGIN + road_cells) + group.position * pitch(),
		group.size * pitch() - Vector2i.ONE * road_cells
	)


## How many blocks a place of this size needs.
func blocks_for(size: Vector2i) -> Vector2i:
	return Vector2i(
		ceili(float(size.x + road_cells) / pitch()), ceili(float(size.y + road_cells) / pitch())
	)


## The block a cell is in, or the nearest one. A road belongs to the block after it.
func block_at(cell: Vector2i) -> Vector2i:
	var from_edge: Vector2i = cell - Vector2i.ONE * MARGIN
	return Vector2i(
		clampi(floori(float(from_edge.x) / pitch()), 0, blocks.x - 1),
		clampi(floori(float(from_edge.y) / pitch()), 0, blocks.y - 1)
	)


## Every block that a rectangle of cells touches.
func blocks_under(area: Rect2i) -> Rect2i:
	var first: Vector2i = block_at(area.position)
	return Rect2i(first, block_at(area.end - Vector2i.ONE) - first + Vector2i.ONE)


func crossing(crossing_id: StringName) -> Dictionary:
	for entry: Dictionary in crossings:
		if StringName(entry["id"] as String) == crossing_id:
			return entry
	return {}


static func _sandbox_file(region_id: StringName) -> String:
	return "%s/%s.json" % [SANDBOX_FOLDER, String(region_id).get_slice(".", 2)]


static func _read(path: String) -> RegionDef:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var schema: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCHEMA))
	if not data is Dictionary or not schema is Dictionary:
		return null
	var validator: SchemaValidator = SchemaValidator.new()
	if not validator.validate(data, schema as Dictionary):
		push_error("%s: %s" % [path, "\n".join(validator.errors)])
		return null
	var def: RegionDef = RegionDef.new()
	def.origin = path
	def.populate(data as Dictionary)
	return def
