class_name BoatMotor
extends RefCounted
## How a boat answers the helm: it turns slowly, needs way on to turn well, keeps going when the
## engine stops, and slides a little to the side. Knows no input and no physics, so that the
## player's boat and the patrol craft share it and its rules can be tested alone.

enum Gear { DRIFT, SLOW, FULL }

const GEAR_NAMES: Array[StringName] = [&"drift", &"slow", &"full"]

var gear: Gear = Gear.DRIFT
## Radians, 0 to the right.
var heading: float = 0.0
## A factor on the speed of full ahead, for a craft that is allowed to give everything.
var full_scale: float = 1.0
## Movement through the water, without the current, in world units per second.
var way: Vector2 = Vector2.ZERO

## A table with `slow_mps`, `full_mps`, `acceleration_mps2`, `drift_drag`, `side_drag`,
## `turn_dps` and `turn_at_rest`.
var _numbers: Dictionary = {}


func _init(numbers: Dictionary) -> void:
	_numbers = numbers


## Moves on by one step and returns the velocity over the ground. `wish` is where the helm
## points, up to length 1. Without one, or in the gear DRIFT, only the water moves the boat.
func step(wish: Vector2, wanted: Gear, current: Vector2, delta: float) -> Vector2:
	gear = wanted if wish != Vector2.ZERO else Gear.DRIFT
	if wish != Vector2.ZERO:
		_turn(wish.angle(), delta)
	var bow: Vector2 = Vector2.from_angle(heading)
	var ahead: float = way.dot(bow)
	var side: Vector2 = way - bow * ahead
	side *= exp(-_number("side_drag") * delta)
	if gear == Gear.DRIFT:
		ahead *= exp(-_number("drift_drag") * delta)
	else:
		# Whoever steers hard about does not also drive hard into the bank.
		var agreement: float = maxf(cos(angle_difference(heading, wish.angle())), 0.2)
		var wanted_speed: float = top_speed(gear) * minf(wish.length(), 1.0) * agreement
		var change: float = Units.m(_number("acceleration_mps2")) * delta
		ahead = move_toward(ahead, wanted_speed, change)
	way = bow * ahead + side
	return way + current


## What is left after running into something.
func stop_against(normal: Vector2) -> void:
	way = way.slide(normal) * 0.6


func top_speed(for_gear: Gear) -> float:
	match for_gear:
		Gear.SLOW:
			return Units.m(_number("slow_mps"))
		Gear.FULL:
			return Units.m(_number("full_mps")) * full_scale
	return 0.0


func _turn(towards: float, delta: float) -> void:
	var pace: float = clampf(way.length() / top_speed(Gear.SLOW), 0.0, 1.0)
	var share: float = lerpf(_number("turn_at_rest"), 1.0, pace)
	heading = rotate_toward(heading, towards, deg_to_rad(_number("turn_dps")) * share * delta)


func _number(key: String) -> float:
	return _numbers[key] as float
