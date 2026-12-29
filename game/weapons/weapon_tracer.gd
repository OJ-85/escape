class_name WeaponTracer
extends Line2D
## The streak of a shot. Only for the eye.

const COLOUR: Color = Color(1.0, 0.86, 0.62, 0.55)
const DRAW_ORDER: int = 20

static var _unlit: CanvasItemMaterial = null


static func trace(near: Node, from: Vector2, to: Vector2, level: Layers.Level) -> void:
	var world: WorldRoot = WorldRoot.current(near.get_tree())
	if world == null:
		return
	if _unlit == null:
		_unlit = CanvasItemMaterial.new()
		_unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var streak: WeaponTracer = WeaponTracer.new()
	streak.points = [from, to]
	streak.width = 1.5
	streak.default_color = COLOUR
	streak.material = _unlit
	streak.z_index = DRAW_ORDER
	world.level_container(level).add_child(streak)
	var tween: Tween = streak.create_tween()
	tween.tween_property(streak, ^"modulate:a", 0.0, WeaponStack.tuning().number("tracer_seconds"))
	tween.tween_callback(streak.queue_free)
