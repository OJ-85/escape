class_name MapLink
extends MapThing
## A ladder, staircase or hatch that takes whoever uses it to the same place on another level.

var _close: Tween


func _ready() -> void:
	interactable.hold_seconds = tuning().number("link.hold_seconds")
	interactable.prompt_key = StringName("world.link.%s" % kind())
	# There is nothing to bump into, and a zipline needs the traversal feature.
	interactable.enabled = kind() != &"zipline"
	super()
	if kind() in [&"hatch", &"ladder"]:
		world_events().link_used.connect(_on_arrival)


func kind() -> StringName:
	return StringName(marker.text("kind", "ladder")) if marker != null else &"ladder"


func target_level() -> Layers.Level:
	return Layers.level_from_name(StringName(marker.text("to", "street")))


func use(actor: Node2D) -> void:
	var from: Layers.Level = LevelBody.level_of(actor)
	actor.global_position = global_position
	WorldRoot.current(get_tree()).change_level(actor, target_level())
	world_events().link_used.emit(actor, from, target_level())


func _on_interacted(actor: Node) -> void:
	# The actor leaves and enters the tree, which its own Interactor must not see half way.
	use.call_deferred(actor)


func _refresh() -> void:
	if kind() != &"hatch":
		show_sprite(StringName("sprite.world.link_%s" % kind()))
		return
	show_sprite(&"sprite.world.hatch_well")
	var lid := ThingMotion.part(visual, &"sprite.world.link_hatch", Vector2(-12, 0))
	lid.offset.x += 48


func start_climb() -> void:
	if _close != null:
		_close.kill()
	climb(0.)


## Current climb progress, independent of the moment the level changes.
func climb(share: float) -> void:
	if kind() == &"hatch":
		# A hinged cover foreshortens to its edge before it tips past vertical.
		var lid := visual.get_child(1) as Sprite2D
		lid.scale.x = Units.ART_SCALE * cos(1.91 * smoothstep(0., .42, share))
	elif kind() == &"ladder":
		visual.rotation = .056 * sin(share * TAU * 2.) * sin(PI * share)
		visual.position.y = .96 * absf(sin(share * TAU * 2.)) * sin(PI * share)


func release_climb() -> void:
	if kind() == &"hatch":
		var lid := visual.get_child(1) as Sprite2D
		_close = lid.create_tween()
		(
			_close
			. tween_property(lid, "scale:x", Units.ART_SCALE, .26)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_IN)
		)
	elif kind() == &"ladder":
		climb(0.)


func _on_arrival(actor: Node, _from: Layers.Level, to: Layers.Level) -> void:
	if LevelBody.level_of(self) != to or not actor is Node2D:
		return
	if global_position.distance_to((actor as Node2D).global_position) > 1.0:
		return
	start_climb()
	if kind() == &"hatch":
		climb(1.)
		release_climb()
	elif kind() == &"ladder":
		_close = visual.create_tween()
		_close.tween_method(climb, .55, 1., .26)
