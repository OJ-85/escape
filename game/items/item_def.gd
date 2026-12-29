class_name ItemDef
extends ContentDef
## Something the player can carry. Starter fields only; the items feature (A6) extends them.

var name_key: StringName = &""
var desc_key: StringName = &""
var icon: StringName = &""
var category: StringName = &""
var stack_max: int = 1
## Barter value.
var value: float = 0.0
