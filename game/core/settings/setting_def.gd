class_name SettingDef
extends ContentDef
## One player setting. The settings screens are built from these.

var name_key: StringName = &""
## The settings page it appears on.
var category: StringName = &""
var type: StringName = &"toggle"
var default: Variant = null
var minimum: float = 0.0
var maximum: float = 1.0
var step: float = 0.05
## For type "choice".
var options: Array[StringName] = []
