class_name MapLink
extends MapThing
## A ladder, staircase or hatch that takes whoever uses it to the same place on another level.


func _ready() -> void:
	interactable.hold_seconds = tuning().number("link.hold_seconds")
	interactable.prompt_key = StringName("world.link.%s" % kind())
	# There is nothing to bump into, and a zipline needs the traversal feature.
	interactable.enabled = kind() != &"zipline"
	super()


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
	show_sprite(StringName("sprite.world.link_%s" % kind()))
