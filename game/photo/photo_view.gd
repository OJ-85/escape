class_name PhotoView
extends RefCounted
## Where the camera of the photo mode may look. It never leaves what was on the screen when the
## game stopped, so it cannot be used to look around corners, and nothing has to be drawn that
## the game had not prepared.

## The middle and the size of what was on the screen, in the world.
var middle: Vector2 = Vector2.ZERO
var full: Vector2 = Vector2.ONE

var most_zoom: float = 4.0
## Above 1 is closer.
var zoom: float = 1.0
## In radians.
var tilt: float = 0.0
## From the middle, in the world.
var shift: Vector2 = Vector2.ZERO


static func create(at: Vector2, size: Vector2) -> PhotoView:
	var view: PhotoView = PhotoView.new()
	view.middle = at
	view.full = size
	return view


func reset() -> void:
	zoom = 1.0
	tilt = 0.0
	shift = Vector2.ZERO


func zoom_by(factor: float) -> void:
	zoom *= factor
	_settle()


func turn_to(angle: float) -> void:
	tilt = angle
	_settle()


## Moves by shares of what is in the picture now, as the eye sees left and right.
func pan(shares: Vector2) -> void:
	shift += (shares * full / zoom).rotated(tilt)
	_settle()


func position() -> Vector2:
	return middle + shift


## The upright area around a picture that is tilted.
func area() -> Vector2:
	return _around(full / zoom)


## A tilted picture needs more room than an upright one, so it has to be closer.
func least_zoom() -> float:
	var needed: Vector2 = _around(full) / full
	return maxf(needed.x, needed.y)


func _around(size: Vector2) -> Vector2:
	var along: float = absf(cos(tilt))
	var across: float = absf(sin(tilt))
	return Vector2(size.x * along + size.y * across, size.x * across + size.y * along)


func _settle() -> void:
	var least: float = least_zoom()
	zoom = clampf(zoom, least, maxf(most_zoom, least))
	var room: Vector2 = ((full - area()) / 2.0).max(Vector2.ZERO)
	shift = shift.clamp(-room, room)
