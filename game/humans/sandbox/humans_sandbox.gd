class_name HumansSandbox
extends Sandbox
## A yard with walls to hide behind and walkable ground around them. Fill it with
## `human spawn` and `infected spawn`, or list who stands where in `cast`.

@export var floor_size: Vector2 = Vector2(1600, 1100)
## Enemy IDs and where they stand, in metres, such as "enemy.scavenger": [Vector2(4, 0)].
@export var cast: Dictionary[StringName, PackedVector2Array] = {}


func _ready() -> void:
	super()
	_add_navigation()
	for id: StringName in cast:
		for at_m: Vector2 in cast[id]:
			add_enemy(id, at_m)


## Humans and infected alike. They look towards the middle.
func add_enemy(id: StringName, at_m: Vector2) -> Node2D:
	var enemy: Node2D = null
	if Content.enemies.get_def(id).has_tag(&"human"):
		enemy = HumanSystem.current(get_tree()).spawn(
			id, at_m * Units.PER_METRE, Layers.Level.STREET
		)
	else:
		enemy = InfectedSystem.current(get_tree()).spawn(
			id, at_m * Units.PER_METRE, Layers.Level.STREET
		)
	enemy.global_rotation = (-at_m).angle()
	return enemy


## Real maps get their navigation from mapc.
func _add_navigation() -> void:
	var half: Vector2 = floor_size / 2.0
	var mesh: NavigationPolygon = NavigationPolygon.new()
	mesh.agent_radius = 13.0
	mesh.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.parsed_collision_mask = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW], Layers.Level.STREET
	)
	mesh.add_outline([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	var source: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(mesh, source, world)
	NavigationServer2D.bake_from_source_geometry_data(mesh, source)
	var region: NavigationRegion2D = NavigationRegion2D.new()
	region.navigation_layers = Layers.nav_bit(Layers.NavKind.WALK, Layers.Level.STREET)
	region.navigation_polygon = mesh
	world.add_child(region)
