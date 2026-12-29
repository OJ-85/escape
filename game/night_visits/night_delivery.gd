extends NightEvent
## Something is left outside: at the doorstep, or in the street under a light that everything
## with eyes comes to. It is there for whoever dares to fetch it, also in the morning.
##
## Params: `items`, `line_key`, `sound`, `at_door`, and for the light `light_m`, `light_colour`
## and `burns_seconds`. `enemies` come to look.

var _light: Node2D = null
var _seconds: float = 0.0


func begin() -> bool:
	var at: Vector2 = NightEntry.NOWHERE
	if def.params.get("at_door", false):
		var step: NightDoorstep = NightDoorstep.of_home(NightSiege.home_around(director.player()))
		at = step.outside if step != null else at
	else:
		at = director.entry_finder().find(director.player().global_position, director.random())
	if at == NightEntry.NOWHERE:
		return false
	var enemies: Array[StringName] = []
	for id: String in def.params.get("enemies", []):
		enemies.append(StringName(id))
	if not enemies.is_empty() and not director.send(enemies):
		return false
	var world: WorldRoot = WorldRoot.current(director.get_tree())
	var items: Dictionary = def.params["items"]
	for id: String in items:
		var stack: ItemStack = ItemStack.create(StringName(id), int(items[id] as float))
		ItemPickup.spawn(world, stack, at, Layers.Level.STREET)
	_burn(world, at)
	Services.audio.play_at(StringName(def.params["sound"] as String), at, Layers.Level.STREET)
	var line: StringName = StringName(def.params["line_key"] as String)
	Events.ui.subtitle_requested.emit(&"", line, NpcRadio.reading_seconds(line))
	return true


func tick(delta: float) -> void:
	_seconds += delta
	if _seconds >= def.param("burns_seconds"):
		end()


func finish() -> void:
	if is_instance_valid(_light):
		_light.queue_free()


func _burn(world: WorldRoot, at: Vector2) -> void:
	_light = Node2D.new()
	_light.add_to_group(Groups.ENTITY)
	var light: WorldLight = WorldLight.new()
	light.radius_m = def.param("light_m")
	light.color = Color.html(def.params["light_colour"] as String)
	light.flicker = 0.35
	_light.add_child(light)
	world.spawn(_light, at, Layers.Level.STREET)
