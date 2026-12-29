class_name NightDoorstep
extends RefCounted
## A door of the hideout and the ground on both sides of it.

const SIDES: Array[float] = [1.0, -1.0]
const STAND_M: float = 1.1

var door: MapDoor = null
var outside: Vector2 = Vector2.ZERO
var inside: Vector2 = Vector2.ZERO


## The first door of a home that leads out and still stands, boarded or not. Null without one.
static func of_home(home: Node2D) -> NightDoorstep:
	for entrance: Node2D in NightSiege.entrances_of(home):
		var place: HideoutBarricade = entrance as HideoutBarricade
		var candidate: MapDoor = (place.host if place != null else entrance) as MapDoor
		if candidate == null or candidate.is_broken:
			continue
		var step: NightDoorstep = NightDoorstep.new()
		step.door = candidate
		step._measure(home.global_position)
		return step
	return null


func is_standing() -> bool:
	return is_instance_valid(door) and not door.is_broken


func level() -> Layers.Level:
	return LevelBody.level_of(door)


## Outside is where the sky is, or else what lies further from the middle of the home.
func _measure(home: Vector2) -> void:
	var is_upright: bool = door.marker != null and door.marker.text("axis") == "y"
	var across: Vector2 = Vector2.RIGHT if is_upright else Vector2.DOWN
	var best: float = -INF
	for side: float in SIDES:
		var place: Vector2 = door.global_position + across * side * Units.m(STAND_M)
		var score: float = Units.to_metres(place.distance_to(home))
		score += 0.0 if _has_roof(place) else 1000.0
		if score > best:
			best = score
			outside = place
			inside = door.global_position * 2.0 - place


func _has_roof(place: Vector2) -> bool:
	for node: Node in door.get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var shade: InteriorShade = node as InteriorShade
		if shade.level == level() and shade.covers(place):
			return true
	return false
