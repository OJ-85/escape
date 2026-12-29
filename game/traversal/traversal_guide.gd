class_name TraversalGuide
extends Node2D
## Shows on the ground what the traverse button would do: a ring where the player would land,
## or a cross where the way is too far. Height is hard to read from above, so this says it.

const YES: Color = Color(0.93, 0.87, 0.7, 0.75)
const NO: Color = Color(0.85, 0.3, 0.22, 0.75)
const SETTING: StringName = &"setting.interface.prompts"
const RING: float = 9.0

## The move that is shown, or null.
var shown: TraversalMove = null

var _traversal: TraversalComponent = null
var _tuning: TuningTable = Content.tuning(&"traversal")


func _init(traversal: TraversalComponent) -> void:
	_traversal = traversal
	name = "Guide"
	top_level = true
	var plain: CanvasItemMaterial = CanvasItemMaterial.new()
	# Readable at night too.
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = plain


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % _tuning.integer("guide.check_frames") != 0:
		return
	shown = _pick()
	queue_redraw()


func _pick() -> TraversalMove:
	var player: PlayerController = Components.entity_of(self) as PlayerController
	if _traversal.is_moving() or not player.has_control() or not Settings.is_on(SETTING):
		return null
	var move: TraversalMove = _traversal.plan()
	# Ladders have a prompt of their own, and nobody aims a slide.
	if move.kind not in [TraversalMove.VAULT, TraversalMove.JUMP, TraversalMove.DROP]:
		return null
	if not move.is_possible() and move.refusal != TraversalMove.TOO_WIDE:
		return null
	return move


func _draw() -> void:
	if shown == null:
		return
	z_index = Layers.z_for(shown.level_from) + 10
	if not shown.is_possible():
		var heading: Vector2 = _traversal.heading()
		var at: Vector2 = shown.from + heading * (_traversal.probe.body_radius + Units.m(1.3))
		for angle: float in [PI / 4.0, -PI / 4.0]:
			var arm: Vector2 = Vector2.from_angle(heading.angle() + angle) * RING * 0.8
			draw_line(at - arm, at + arm, NO, 2.0, true)
		return
	var way: Vector2 = shown.direction()
	var length: float = shown.from.distance_to(shown.to)
	var start: float = _traversal.probe.body_radius + 6.0
	draw_dashed_line(
		shown.from + way * start, shown.to - way * RING, Color(YES, 0.35), 1.5, 5.0, true, true
	)
	if length > RING:
		draw_arc(shown.to, RING, 0.0, TAU, 28, YES, 1.5, true)
	if shown.kind == TraversalMove.DROP:
		draw_arc(shown.to, RING * 0.5, 0.0, TAU, 20, YES, 1.5, true)
