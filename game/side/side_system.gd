class_name SideSystem
extends Node
## Furnishes locations with the things and people of the side stories as soon as they are in the
## world. What a story knows lives in quests and flags, so nothing here is saved.

const GROUP: StringName = &"side_system"
const KIND: StringName = &"side"
const CHECK_SECONDS: float = 0.5

var _furnished: Dictionary[int, bool] = {}
var _until_check: float = 0.0


static func current(tree: SceneTree) -> SideSystem:
	return tree.get_first_node_in_group(GROUP) as SideSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = CHECK_SECONDS
		furnish_all()


func furnish_all() -> void:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if not _furnished.has(node.get_instance_id()):
			_furnished[node.get_instance_id()] = true
			_furnish(node as MapLocation)


func _furnish(location: MapLocation) -> void:
	for each: ContentDef in Content.registry(KIND).all():
		var def: SideSpotDef = each as SideSpotDef
		if def.location != location.location_id:
			continue
		var at: Vector2 = location.cell_to_world(def.cell)
		if def.person != &"":
			NpcSystem.current(get_tree()).add(
				def.person, StorySpot.at(at, Layers.Level.STREET), def.id
			)
		else:
			_place(def, location)


## Part of the location, so that it goes when the location goes.
func _place(def: SideSpotDef, location: MapLocation) -> void:
	var spot: EncounterSpot = (
		(load(EncounterSpot.SCENE) as PackedScene).instantiate() as EncounterSpot
	)
	spot.name = String(def.id).get_slice(".", 1)
	spot.dialogue = def.dialogue
	spot.prompt_key = def.use_key
	spot.hold_seconds = def.hold
	spot.is_wanted = func() -> bool: return StoryRules.all_met(def.when)
	put(spot, location, def.cell, def.prop, def.angle)


## Lays a usable thing on the ground of a location, with a picture if it has one.
static func put(
	spot: EncounterSpot,
	location: MapLocation,
	cell: Vector2i,
	prop: StringName = &"",
	angle: float = 0.0
) -> void:
	(spot.get_node("LevelBody") as LevelBody).level = Layers.Level.STREET
	if prop != &"":
		var picture: Sprite2D = Assets.sprite(prop)
		picture.z_index = EncounterStage.PROP_Z
		picture.light_mask = Layers.light_bit(Layers.Level.STREET)
		picture.rotation_degrees = angle
		spot.add_child(picture)
	spot.position = location.to_local(location.cell_to_world(cell))
	location.add_child(spot)
