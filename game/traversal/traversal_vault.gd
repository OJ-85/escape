class_name TraversalVault
extends Node2D
## A stretch of fence that infected can find a way across. Made by the map compiler, see the
## `vault` marker in docs/contracts/map_blueprints.md.

var _marker: MapMarker = null


func map_setup(marker: MapMarker) -> void:
	_marker = marker


func _ready() -> void:
	var area: NavigationPolygon = NavigationPolygon.new()
	var points: PackedVector2Array = []
	for point: Vector2 in _marker.way:
		points.append(point - Vector2.ONE * Units.PER_METRE * 0.5)
	area.vertices = points
	area.add_polygon(PackedInt32Array(range(points.size())))
	var region: NavigationRegion2D = NavigationRegion2D.new()
	region.navigation_polygon = area
	region.navigation_layers = Layers.nav_bit(Layers.NavKind.VAULT, _marker.level)
	region.enter_cost = Units.m(Content.tuning(&"traversal").number("infected.vault_path_cost_m"))
	add_child(region)
