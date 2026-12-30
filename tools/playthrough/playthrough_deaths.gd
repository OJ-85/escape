class_name PlaythroughDeaths
extends RefCounted
## What the bot learns from dying: where not to walk again, and which backpack is worth fetching.

## How far around a death it takes another way.
const SHUNNED_CELLS: int = 20
const WEIGHT: float = 3.0
## A second death this close to the backpack means that it stays there.
const SAME_PLACE_M: float = 30.0

## Where the backpack was left by a death on the street, or INF.
var lost_at: Vector2 = Vector2.INF
## The region of the last death.
var region: StringName = &""

var _cells: Dictionary[StringName, Array] = {}


func note(at: Vector2, level: Layers.Level, tree: SceneTree) -> void:
	var here: StringName = RegionService.current().region_id
	var is_again: bool = (
		here == region and lost_at.is_finite() and at.distance_to(lost_at) < Units.m(SAME_PLACE_M)
	)
	lost_at = at if level == Layers.Level.STREET and not is_again else Vector2.INF
	region = here
	var cells: Array = _cells.get_or_add(here, [])
	cells.append(RegionPlay.current(tree).plan.world_to_cell(at))


func shun(streets: PlaythroughStreets) -> void:
	for cell: Vector2i in _cells.get(streets.region, []) as Array:
		streets.avoid(cell, SHUNNED_CELLS, WEIGHT)
