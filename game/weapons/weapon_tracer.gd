class_name WeaponTracer
extends Line2D
## The streak of a shot. Only for the eye.

const COLOUR: Color = Color(1.0, 0.86, 0.62, 0.55)
const DRAW_ORDER: int = 20

static var _unlit: CanvasItemMaterial = null


## The drawn barrel follows the pose. Leave the ray, light and noise at the simulation origin.
static func barrel(entity: Node, gun: StringName, fallback: Vector2) -> Vector2:
	var rig := entity.get_node_or_null(^"Visual") as ArtRig
	if rig == null or rig.socket(&"hand_r") == null:
		return fallback
	var key := StringName(String(gun).replace("weapon.", "sprite.weapons."))
	if not Assets.has(key):
		return fallback
	for child: Node in rig.socket(&"hand_r").get_children():
		var sprite := child as Sprite2D
		if (
			sprite != null
			and not sprite.is_queued_for_deletion()
			and sprite.texture == Assets.texture(key)
		):
			return sprite.to_global(Vector2(sprite.get_rect().end.x, 0))
	return fallback


static func trace(
	near: Node, from: Vector2, to: Vector2, level: Layers.Level, gun: StringName = &"weapon.pistol"
) -> void:
	var world: WorldRoot = WorldRoot.current(near.get_tree())
	if world == null:
		return
	if _unlit == null:
		_unlit = CanvasItemMaterial.new()
		_unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var streak: WeaponTracer = WeaponTracer.new()
	streak.points = [from, to]
	var tint := COLOUR
	match gun:
		&"weapon.crossbow":
			tint = Color("95785566")
			streak.points = [to.move_toward(from, Units.m(0.55)), to]
			streak.width = 2.1
		&"weapon.shotgun":
			streak.width = 0.85
			tint.a = 0.30
		&"weapon.rifle":
			streak.width = 1.75
		_:
			streak.width = 1.35
	tint.a *= lerpf(.18, 1., AccessFlash.amount())
	streak.default_color = tint
	streak.material = _unlit
	streak.z_index = DRAW_ORDER
	world.level_container(level).add_child(streak)
	var tween: Tween = streak.create_tween()
	tween.tween_property(streak, ^"modulate:a", 0.0, WeaponStack.tuning().number("tracer_seconds"))
	tween.tween_callback(streak.queue_free)
