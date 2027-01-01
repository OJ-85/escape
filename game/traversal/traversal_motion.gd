class_name TraversalMotion
extends Node2D
## Draw the move on the same physics ticks that carry the player over an obstacle.
## No extra time is added for takeoff, landing or recovery.

var _rig: ArtRig
var _shadow: Sprite2D
var _size: Vector2
var _shade: Color
var _move: TraversalMove
var _link: TraversalLink
var _share: float
var _scraped: bool
var _chips: Vector2
var _age: float = 1.0
var _roof: bool


func _init(rig: ArtRig) -> void:
	_rig = rig
	name = "TraversalMotion"
	top_level = true
	set_process(false)
	for child: Node in rig.get_children():
		if (
			child is Sprite2D
			and (child as Sprite2D).texture == Assets.texture(&"sprite.fx.shadow_body")
		):
			_shadow = child as Sprite2D
			_size = _shadow.scale
			_shade = _shadow.modulate
			break


func begin(move: TraversalMove, pose: StringName, tired: bool) -> void:
	_move = move
	_scraped = false
	_share = 0
	z_index = Layers.z_for(move.level_from) + 10
	if move.kind == TraversalMove.VAULT:
		if _window(move):
			pose = &"window"
		elif tired:
			pose = &"vault_slow"
	_rig.set_process(false)
	_rig.set_stance(&"")
	_rig.velocity = Vector2.ZERO
	if move.kind == TraversalMove.CLIMB:
		_link = TraversalLink.nearest(get_tree(), move.to, move.level_from, 1.)
		if _link != null:
			_link.start_climb()
		# A pipe can change floors without any horizontal travel. Drive one cycle
		# by rung distance instead of deriving it from the player's XY position.
		_rig.set_only_gait(pose)
		_rig.velocity = (
			Vector2.from_angle(_rig.global_rotation) * _rig.def.clips[pose].stride / move.seconds
		)
		_rig.advance(0)
		_rig.release()
	else:
		_rig.play(pose, move.seconds)
	_rig.advance(0)
	queue_redraw()


func _window(move: TraversalMove) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(
		move.from, move.to, Layers.bit(Layers.Category.LOW, move.level_from)
	)
	var hit := _rig.get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.get("collider") is MapWindow


func step(share: float, swell: float) -> void:
	var arc := sin(share * PI)
	var lift := maxf(0, swell) * arc
	_rig.scale = Vector2.ONE * (1 + swell * arc)
	_rig.position = Vector2.UP.rotated(-_rig.global_rotation) * Units.m(lift * 2.45)
	if _shadow != null:
		_shadow.position = -_rig.position / _rig.scale
		_shadow.scale = _size * (1 - lift) / _rig.scale
		_shadow.modulate.a = _shade.a * (1 - 1.1 * lift)
	_rig.set_stance(&"")
	_rig.advance((share - _share) * _move.seconds)
	_share = share
	if is_instance_valid(_link):
		_link.climb(share)
	if (
		not _scraped
		and share >= .32
		and _move.kind in [TraversalMove.VAULT, TraversalMove.MANTLE, TraversalMove.CLIMB]
	):
		_scraped = true
		_scatter(_rig.socket(&"hand_l").global_position, false)
	if _move.kind in [TraversalMove.GRAPPLE, TraversalMove.ZIPLINE, TraversalMove.JUMP]:
		queue_redraw()


func end(interrupted: bool) -> void:
	var move := _move
	_move = null
	if is_instance_valid(_link):
		_link.release_climb()
	_link = null
	_rig.scale = Vector2.ONE
	_rig.position = Vector2.ZERO
	_rig.velocity = Vector2.ZERO
	_rig.set_only_gait(&"")
	if _shadow != null:
		_shadow.position = Vector2.ZERO
		_shadow.scale = _size
		_shadow.modulate = _shade
	_rig.set_process(true)
	queue_redraw()
	if HealthComponent.of(_rig).is_dead():
		return
	if interrupted:
		# Let all stagger listeners run before choosing the interrupted climb pose.
		_slip.call_deferred()
		return
	_rig.release()
	if move.kind == TraversalMove.DROP:
		# A successful roll replaces this pose on this same tick.
		_rig.play(&"land_hard")
	elif move.kind not in [TraversalMove.SLIDE, TraversalMove.ROLL]:
		_rig.play(&"land")
	_rig.advance(0)
	var foot := _rig.socket(&"leg_l").global_position
	if move.kind != TraversalMove.DROP:
		Events.fx.effect_requested.emit(&"fx.dust", foot, move.level_to, {})
	if move.level_to == Layers.Level.ROOF:
		z_index = Layers.z_for(move.level_to) + 10
		_scatter(foot, true)


func _slip() -> void:
	if _move == null and not HealthComponent.of(_rig).is_dead():
		_rig.play(&"slip")


func _scatter(at: Vector2, roof: bool) -> void:
	_chips = at
	_roof = roof
	_age = 0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= .42:
		set_process(false)


func _draw() -> void:
	if _move != null:
		var hand := _rig.socket(&"hand_r").global_position
		if _move.kind == TraversalMove.JUMP:
			UiGround.jump(self, _move.to, _move.to - _move.from, _share)
		elif _move.kind == TraversalMove.GRAPPLE:
			draw_line(hand, _move.to, Color("bead87"), 1.1, true)
		elif _move.kind == TraversalMove.ZIPLINE:
			var wheel := Geometry2D.get_closest_point_to_segment(hand, _move.from, _move.to)
			draw_line(hand, wheel, Color("ccab78"), 1.5, true)
			draw_circle(wheel, 2.5, Color("403832"))
			draw_circle(wheel, 1.35, Color("d6ad61"))
	if _age >= .42:
		return
	var t := _age / .42
	var ink := Color("ad6842") if _roof else Color("d9d3ba")
	ink.a = 1 - t * t
	for i: int in 6:
		var way := Vector2.from_angle(i * 2.4)
		var spot := _chips + way * (3 + i * 2) * (1 - (1 - t) * (1 - t))
		spot.y -= (3 + i) * 4 * t * (1 - t)
		draw_line(
			spot, spot + way.rotated(t * 5) * (3.4 if _roof else 1.6), ink, 2 if _roof else 1, true
		)
