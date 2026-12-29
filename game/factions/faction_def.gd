class_name FactionDef
extends ContentDef
## One of the groups that people belong to, from content/factions.

var name_key: StringName = &""
var desc_key: StringName = &""
## The team its people have on hitboxes and hurtboxes.
var team: StringName = &""
var start: int = 0
## Faction ID to the share of a gain that this rival takes badly.
var rivals: Dictionary = {}
