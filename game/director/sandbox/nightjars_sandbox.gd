extends Sandbox
## A pack of three Nightjars across the street from the player, who stands on a roof. In the
## south-west corner of that roof burns an ultraviolet lamp.

const PACK_AT: Vector2 = Vector2(560, -700)
const LAMP_AT: Vector2 = Vector2(-120, -640)


func _ready() -> void:
	super()
	var lamp: Node2D = Node2D.new()
	lamp.name = "UvLamp"
	lamp.add_to_group(Groups.ENTITY)
	lamp.add_child(LevelBody.new())
	var light: WorldLight = WorldLight.new()
	light.color = Color(0.62, 0.4, 1.0)
	light.radius_m = 6.0
	light.uv = 1.0
	lamp.add_child(light)
	world.spawn(lamp, LAMP_AT, Layers.Level.ROOF)
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	for index: int in 3:
		var place: Vector2 = PACK_AT + Vector2.RIGHT * Units.m(index)
		system.spawn(&"enemy.nightjar", place, Layers.Level.ROOF)
