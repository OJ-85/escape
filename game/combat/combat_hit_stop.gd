class_name CombatHitStop
extends Node
## Slows the whole game for a moment when a hit lands. Lives as long as the world.

var _left: float = 0.0
var _is_slowed: bool = false
var _scale_before: float = 1.0


func _init() -> void:
	# Keeps counting in the pause menu, so that menus never run in slow motion.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Events.fx.hit_stop_requested.connect(_on_requested)


func _exit_tree() -> void:
	_finish()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta / Engine.time_scale
	if _left <= 0.0:
		_finish()


func is_stopped() -> bool:
	return _is_slowed


func _on_requested(seconds: float) -> void:
	if seconds <= 0.0 or not Settings.is_on(&"setting.combat.hit_stop"):
		return
	var tuning: TuningTable = CombatDamage.tuning()
	if not _is_slowed:
		_is_slowed = true
		_scale_before = Engine.time_scale
		Engine.time_scale = _scale_before * tuning.number("hit_stop.time_scale")
	# Several hits in one swing do not add up.
	_left = maxf(_left, minf(seconds, tuning.number("hit_stop.limit_seconds")))


func _finish() -> void:
	if _is_slowed:
		_is_slowed = false
		Engine.time_scale = _scale_before
	_left = 0.0
