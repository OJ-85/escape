class_name InfectedGrowth
extends Node2D
## A swelling, boil or plate, drawn as a cluster of lit lumps. Stands in for painted art.

const OUTLINE: float = 1.18

@export var radius_m: float = 0.2
@export var colour: Color = Color(0.7, 0.68, 0.55)
## Lumps around the middle one.
@export var lumps: int = 5
## Changes the arrangement and nothing else.
@export var variant: int = 1


func _draw() -> void:
	var radius: float = Units.m(radius_m)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = variant
	var places: Array[Vector3] = [Vector3(0.0, 0.0, radius * 0.72)]
	for index: int in lumps:
		var way: Vector2 = Vector2.from_angle(TAU * index / lumps + random.randf_range(-0.3, 0.3))
		var at: Vector2 = way * radius * random.randf_range(0.5, 0.66)
		places.append(Vector3(at.x, at.y, radius * random.randf_range(0.28, 0.42)))
	for place: Vector3 in places:
		draw_circle(Vector2(place.x, place.y), place.z * OUTLINE, colour.darkened(0.72))
	for place: Vector3 in places:
		draw_circle(Vector2(place.x, place.y), place.z, colour.darkened(0.25))
	for place: Vector3 in places:
		var shine: Vector2 = Vector2(place.x, place.y) - Vector2.ONE * place.z * 0.18
		draw_circle(shine, place.z * 0.6, colour)
