extends Sandbox
## One place of Brennock, with the player on the first marker of a type.

@export var place: String = "market_hall"
@export var start_type: StringName = &"weak_roof"
## From that marker, in cells.
@export var start_offset: Vector2i = Vector2i(-2, 0)
@export var hour: float = 12.0

var map: MapLocation = null


func _ready() -> void:
	var path: String = "res://content/locations/brennock/%s.tscn" % place
	map = (load(path) as PackedScene).instantiate() as MapLocation
	add_child(map)
	start_hour = hour
	var start: MapMarker = map.markers(start_type)[0]
	player_position = start.global_position() + Vector2(start_offset) * Units.PER_METRE
	super()
	player.call(&"place", player_position, start.level)
	WorldStreamer.current(get_tree()).load_now(player_position)
