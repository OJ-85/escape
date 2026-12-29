class_name SideSpotDef
extends ContentDef
## Something or somebody that a side story puts into a location, from content/side.
## See docs/features/side.md.

## The location and the cell of its street level.
var location: StringName = &""
var cell: Vector2i = Vector2i.ZERO
## Whoever lives here. Then nothing below matters.
var person: StringName = &""
## What lies there, and how it is turned, in degrees. It stays when the story is over.
var prop: StringName = &""
var angle: float = 0.0
var use_key: StringName = &""
var hold: float = 0.0
## The conversation it opens while all of `when` is true.
var dialogue: StringName = &""
var when: Array[Dictionary] = []
