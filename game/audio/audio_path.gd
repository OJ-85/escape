class_name AudioPath
extends RefCounted
## How sound gets from its source to the player: which bus it takes and how much it loses.

const MUFFLED_BUS: StringName = &"WorldMuffled"
const CLEAR_BUS: StringName = &"World"
const REVERB_BUSES: Dictionary[StringName, StringName] = {
	&"interior": &"ReverbInterior", &"sewer": &"ReverbSewer", &"mine": &"ReverbMine"
}

var bus: StringName = CLEAR_BUS
var loss_db: float = 0.0


## `near` is any node of the world the sound is in.
static func find(
	near: Node2D, from: Vector2, from_level: Layers.Level, to: Vector2, to_level: Layers.Level
) -> AudioPath:
	var tuning: TuningTable = Content.tuning(&"audio")
	var path: AudioPath = AudioPath.new()
	if from_level != to_level:
		path.bus = MUFFLED_BUS
		path.loss_db = -tuning.number("occlusion.level_loss_db") * absi(from_level - to_level)
	elif is_walled(near, from, to, from_level):
		path.bus = MUFFLED_BUS
		path.loss_db = -tuning.number("occlusion.wall_loss_db")
	else:
		path.bus = REVERB_BUSES.get(space_at(near, from, from_level), CLEAR_BUS)
	return path


## Smoke and crops hide things but let sound through, so this is not SightQuery.
static func is_walled(near: Node2D, from: Vector2, to: Vector2, level: Layers.Level) -> bool:
	var walls: int = Layers.bit(Layers.Category.SOLID, level)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, walls)
	return not near.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## The kind of room at a place: a key of REVERB_BUSES, or empty in the open.
static func space_at(near: Node2D, at: Vector2, level: Layers.Level) -> StringName:
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = Layers.bit(Layers.Category.ZONE, level)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for found: Dictionary in near.get_world_2d().direct_space_state.intersect_point(query):
		if found["collider"] is AudioReverbZone:
			return (found["collider"] as AudioReverbZone).space
	# Everything below ground echoes, unless a zone says how.
	return &"sewer" if level == Layers.Level.BELOW else &""
