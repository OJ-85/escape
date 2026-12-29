class_name RegionStock
extends RefCounted
## Loads what a region needs while the loading screen is open, and holds on to it for as long as
## the region is. Without it every first tree and every first Brute stops the game for a moment,
## and again after the last one of them has left the world.

## Families of small pictures that turn up anywhere.
const EVERYWHERE: Array[String] = [
	"sprite.infected.",
	"sprite.people.",
	"sprite.weapons.",
	"sprite.machines.",
	"sprite.fx.",
	"sprite.hideout."
]
## The loading screen draws again after this long.
const SLICE_MS: int = 30

var _held: Dictionary[String, Resource] = {}
var _pictures: Dictionary[StringName, Texture2D] = {}
var _slice_from: int = 0


## `locations` are in the world already. Takes many frames.
func fill(tree: SceneTree, def: RegionDef, locations: Array[MapLocation]) -> void:
	var pictures: Dictionary[StringName, bool] = {}
	var enemies: Dictionary[StringName, bool] = {}
	var types: Dictionary[StringName, bool] = {}
	var tiles: Dictionary[String, bool] = {}
	for location: MapLocation in locations:
		for part: MapPart in location.parts:
			for id: String in part.prop_assets:
				pictures[StringName(id)] = true
			for tile: String in part.palette:
				tiles["%s %s" % [location.region(), tile]] = true
			for marker: Dictionary in part.markers:
				types[marker["type"] as StringName] = true
				var enemy: String = (marker["props"] as Dictionary).get("enemy", "")
				if enemy != "":
					enemies[StringName(enemy)] = true
	for group: Dictionary in def.population.get("types", []):
		enemies[StringName(group["enemy"] as String)] = true
	for spawn: NightSpawnDef in Content.registry(&"night_spawns").all():
		enemies[spawn.enemy] = true
	for prefix: String in EVERYWHERE + ["sprite.%s." % String(def.id).get_slice(".", 1)]:
		for id: StringName in Assets.ids(prefix):
			pictures[id] = true
	_slice_from = Time.get_ticks_msec()
	for type: StringName in types:
		var entry: ExtensionEntry = Extensions.pick(MapChunk.MARKER_SLOT, type)
		if entry != null:
			_hold(entry.resource_path)
			await _breathe(tree)
	for id: StringName in enemies:
		_hold_enemy(Content.enemies.get_def(id) as EnemyDef)
		await _breathe(tree)
	LightShape.texture(PI, 0.0)
	await _breathe(tree)
	for tile: String in tiles:
		MapTiles.of(tile.get_slice(" ", 0)).source(tile.get_slice(" ", 1))
		await _breathe(tree)
	for id: StringName in pictures:
		_pictures[id] = Assets.texture(id)
		await _breathe(tree)


## Whether a picture, by asset ID, or a file, by path, is in memory for good.
func holds(what: String) -> bool:
	return _held.has(what) or _pictures.has(StringName(what))


func _hold_enemy(def: EnemyDef) -> void:
	for path: String in [def.scene, def.visual, def.behaviour]:
		_hold(path)


func _hold(path: String) -> void:
	if path != "" and not _held.has(path):
		_held[path] = load(path)


func _breathe(tree: SceneTree) -> void:
	if Time.get_ticks_msec() - _slice_from >= SLICE_MS:
		await tree.process_frame
		_slice_from = Time.get_ticks_msec()
