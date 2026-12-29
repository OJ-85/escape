class_name RegionPlace
extends RefCounted
## One location in a RegionPlan.

const LANDMARK: StringName = &"landmark"
const SITE: StringName = &"site"
## A small thing to find, away from the houses.
const SCENE: StringName = &"scene"
const CROSSING: StringName = &"crossing"

var location_id: StringName = &""
var kind: StringName = SITE
## Its north-west corner, in cells of the region.
var cell: Vector2i = Vector2i.ZERO
var size: Vector2i = Vector2i.ZERO
## The blocks it takes up, and in which nothing else stands.
var blocks: Rect2i = Rect2i()


func area() -> Rect2i:
	return Rect2i(cell, size)


func info() -> RegionPlaceInfo:
	return RegionPlaceInfo.of(location_id)
