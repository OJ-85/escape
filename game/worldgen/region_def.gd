class_name RegionDef
extends ContentDef
## A region as written in content/regions: which places it has and the rules for laying them
## out. RegionGenerator turns it into a RegionPlan. The schema describes every field.
##
## A region is a grid of square blocks with roads between and around them. Everything here
## counts cells from the north-west corner of the region.

## Ground outside the outer road, so that the camera never shows an empty world.
const MARGIN: int = 20
const SANDBOX_FOLDER: String = "res://content/regions/_sandbox"
const SCHEMA: String = "res://content/regions/_schema/schema.json"

static var _sandbox: Dictionary[StringName, RegionDef] = {}

var name_key: StringName = &""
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


## Like Content, but also knows the test regions, whose IDs start with `region.sandbox.`.
static func find(region_id: StringName) -> RegionDef:
	var registry: ContentRegistry = Content.registry(&"regions")
	if registry.has(region_id):
		return registry.get_def(region_id) as RegionDef
	if not _sandbox.has(region_id):
		var file: String = "%s.json" % String(region_id).get_slice(".", 2)
		var def: RegionDef = _read(SANDBOX_FOLDER.path_join(file))
		if def == null or def.id != region_id:
			push_error("Unknown region: %s" % region_id)
			return null
		_sandbox[region_id] = def
	return _sandbox[region_id]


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


func crossing(crossing_id: StringName) -> Dictionary:
	for entry: Dictionary in crossings:
		if StringName(entry["id"] as String) == crossing_id:
			return entry
	return {}


static func _read(path: String) -> RegionDef:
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
