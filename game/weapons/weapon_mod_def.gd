class_name WeaponModDef
extends ContentDef
## Something fitted to a weapon, from content/weapon_mods. `mod.shock_coil` is the item
## `item.shock_coil` while it is not fitted.

## Kinds of weapon it can be fitted to.
var fits: Array[StringName] = []

## Factors. The factors of two mods are multiplied.
var damage_scale: float = 1.0
var wear_scale: float = 1.0
var noise_scale: float = 1.0
var spread_scale: float = 1.0
## On what a swing costs, and on how far it throws somebody off balance.
var stamina_scale: float = 1.0
var stagger_scale: float = 1.0
var magazine_scale: float = 1.0

## A second hit with every hit of the weapon: {"type", "amount", "stagger"}.
var extra_hit: Dictionary = {}
## Chance to cause a wound with a hit, by the name of the wound.
var wounds: Dictionary = {}
## A light on the weapon while it is held: {"radius_m", "brightness", "uv", "colour",
## "exposure"}. The last is how far it lights up who holds it.
var light: Dictionary = {}


static func item_of(mod_id: StringName) -> StringName:
	return StringName(String(mod_id).replace("mod.", "item."))


## The mod that an item becomes when it is fitted, or null.
static func of_item(item_id: StringName) -> WeaponModDef:
	var mod_id: StringName = StringName(String(item_id).replace("item.", "mod."))
	if not Content.registry(&"weapon_mods").has(mod_id):
		return null
	return Content.registry(&"weapon_mods").get_def(mod_id) as WeaponModDef
