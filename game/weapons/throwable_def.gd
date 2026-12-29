class_name ThrowableDef
extends ContentDef
## What happens to something that is thrown or launched, from content/throwables.
## `throwable.bottle` belongs to `item.bottle`; one without an item is launched by a gun.

var range_m: float = 12.0
## The picture in flight, drawn at `picture_scale`.
var picture: StringName = &""
var picture_scale: float = 0.35
## Goes off when it touches a wall or a body, and not only on the ground.
var bursts_on_contact: bool = false
## Seconds on the ground before it goes off.
var fuse_seconds: float = 0.0
## For whoever it hits in flight: {"type", "amount", "stagger", "knockback_m"}.
var hit: Dictionary = {}
## For everybody near when it goes off: the same, with "radius_m".
var blast: Dictionary = {}
## What stays: {"seconds", "radius_m", "type", "damage_per_second", "light", "flames",
## "effect", "sound", "noise", "noise_seconds"}. Only `seconds` is required.
var zone: Dictionary = {}
var noise: StringName = &""
var sound: StringName = &""
var effect: StringName = &""
var shake: float = 0.0


## The definition for an item, or null when it cannot be thrown.
static func of(stack: ItemStack) -> ThrowableDef:
	if stack == null:
		return null
	return by_id(StringName(String(stack.item_id).replace("item.", "throwable.")))


static func by_id(wanted: StringName) -> ThrowableDef:
	var known: ContentRegistry = Content.registry(&"throwables")
	return known.get_def(wanted) as ThrowableDef if known.has(wanted) else null
