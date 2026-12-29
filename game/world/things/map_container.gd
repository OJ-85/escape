class_name MapContainer
extends MapThing
## The shell of a container: it stands there and reports when it is searched. What it holds is
## up to the items feature, which reads `kind` and `loot`.

## Has been searched before.
var is_opened: bool = false


func _ready() -> void:
	interactable.hold_seconds = tuning().number("container.search_seconds")
	super()


## Such as &"shelf".
func kind() -> StringName:
	return StringName(marker.text("kind")) if marker != null else &""


## The ID of the loot table.
func loot() -> StringName:
	return StringName(marker.text("loot")) if marker != null else &""


func save_state() -> Dictionary:
	return {"opened": is_opened}


func load_state(state: Dictionary) -> void:
	is_opened = state["opened"] as bool


func _on_interacted(actor: Node) -> void:
	is_opened = true
	Events.items.container_opened.emit(actor, self)


func _refresh() -> void:
	var own: StringName = StringName("sprite.world.container_%s" % kind())
	show_sprite(own if Assets.has(own) else &"sprite.world.container")
