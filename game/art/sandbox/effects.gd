class_name ArtEffectsSandbox
extends Sandbox
## Shows every effect side by side, again and again.

const COLUMNS: int = 4
const STEP: Vector2 = Vector2(110.0, 90.0)
const REPEAT_SECONDS: float = 2.0

var _wait: float = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = REPEAT_SECONDS
		show_all()


func show_all() -> void:
	var ids: Array[StringName] = Content.registry(&"effects").ids()
	for index: int in ids.size():
		var cell: Vector2 = Vector2(index % COLUMNS - 1.5, floorf(float(index) / COLUMNS) - 0.5)
		var params: Dictionary = {}
		if String(ids[index]).begins_with("fx.combat"):
			params["direction"] = Vector2.RIGHT
		Events.fx.effect_requested.emit(ids[index], cell * STEP, Layers.Level.STREET, params)
