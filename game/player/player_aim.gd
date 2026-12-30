class_name PlayerAim
extends Node
## Where the player aims: the right stick when it is tilted, otherwise the mouse pointer if the
## mouse was used last. Runs while paused, so it knows where the pointer went in a menu.

## A resting stick jitters a little. Only a real push takes aim away from the mouse.
const STICK_WAKES_AT: float = 0.4
## Within this distance of the player the pointer gives no steady direction.
const POINTER_DEAD_ZONE: float = 6.0

var mouse_used_last: bool = false
## Takes the direction and returns a better one. For aim assistance.
var assist: Callable = Callable()

var _pointer: Vector2 = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse_used_last = true
		_pointer = (event as InputEventMouse).position
	elif event is InputEventJoypadButton:
		mouse_used_last = false
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) >= STICK_WAKES_AT:
			mouse_used_last = false


## The direction to aim from a point in the world, or zero when nothing is aiming.
func direction_from(origin: Vector2) -> Vector2:
	var direction: Vector2 = _own_direction(origin)
	return assist.call(direction) as Vector2 if assist.is_valid() else direction


func _own_direction(origin: Vector2) -> Vector2:
	var stick: Vector2 = _stick()
	if stick != Vector2.ZERO:
		return stick.normalized()
	if not mouse_used_last:
		return Vector2.ZERO
	var target: Vector2 = get_viewport().canvas_transform.affine_inverse() * _pointer
	if origin.distance_to(target) < POINTER_DEAD_ZONE:
		return Vector2.ZERO
	return origin.direction_to(target)


## How far the aim reaches from the middle of the screen, up to length 1. For the camera.
func reach() -> Vector2:
	var stick: Vector2 = _stick()
	if stick != Vector2.ZERO or not mouse_used_last:
		return stick
	var half: Vector2 = get_viewport().get_visible_rect().size / 2.0
	return ((_pointer - half) / minf(half.x, half.y)).limit_length(1.0)


func _stick() -> Vector2:
	return Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
