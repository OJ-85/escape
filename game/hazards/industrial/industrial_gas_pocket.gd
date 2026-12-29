class_name IndustrialGasPocket
extends RefCounted
## How much gas hangs around one leak, from 0 to 1. It builds up while the valve is open, thins
## out once it is closed, and burns in one go when there is enough of it.

var fill: float = 0.0

var _tuning: TuningTable = Content.tuning(&"industrial")


func advance(delta: float, is_leaking: bool) -> void:
	var seconds: float = _tuning.number("gas.fill_seconds" if is_leaking else "gas.clear_seconds")
	fill = move_toward(fill, 1.0 if is_leaking else 0.0, delta / seconds)


func can_burn() -> bool:
	return fill >= _tuning.number("gas.burns_from")


func is_choking() -> bool:
	return fill >= _tuning.number("gas.chokes_from")


## Uses up all of it. Returns the strength of the blast from 0 to 1, or 0 when it is too thin.
func burn() -> float:
	if not can_burn():
		return 0.0
	var strength: float = fill
	fill = 0.0
	return strength
