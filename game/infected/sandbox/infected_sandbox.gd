extends Sandbox
## A sandbox that also has navigation around its walls and can fill itself with infected.

@export var floor_size: Vector2 = Vector2(1920, 1280)
@export var crowd_id: StringName = &"enemy.husk"
@export var crowd_count: int = 0
@export var crowd_spacing_m: float = 1.2


func _ready() -> void:
	super()
	_add_navigation()
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var columns: int = ceili(sqrt(crowd_count))
	for index: int in crowd_count:
		var cell: Vector2 = Vector2(index % columns, floorf(float(index) / columns))
		var at: Vector2 = (cell - Vector2.ONE * (columns - 1) / 2.0) * Units.m(crowd_spacing_m)
		system.spawn(crowd_id, at, Layers.Level.STREET)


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
