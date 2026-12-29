class_name CapturePath
extends Camera2D
## A camera on rails: it passes through points at given seconds, slowing down at both ends.

var _times: Array[float] = []
var _places: Array[Vector2] = []
var _zooms: Array[float] = []
var _seconds: float = 0.0


func add_point(second: float, place: Vector2, zoom_factor: float) -> void:
	_times.append(second)
	_places.append(place)
	_zooms.append(zoom_factor)
	show_second(0.0)


func _process(delta: float) -> void:
	_seconds += delta
	show_second(_seconds)


func show_second(second: float) -> void:
	var next: int = 0
	while next < _times.size() - 1 and _times[next] < second:
		next += 1
	var last: int = maxi(next - 1, 0)
	var share: float = 1.0
	if next != last:
		share = clampf(inverse_lerp(_times[last], _times[next], second), 0.0, 1.0)
	share = smoothstep(0.0, 1.0, share)
	global_position = _places[last].lerp(_places[next], share)
	# In steps of the same proportion, or zooming seems to speed up on the way out.
	zoom = Vector2.ONE * _zooms[last] * pow(_zooms[next] / _zooms[last], share)
