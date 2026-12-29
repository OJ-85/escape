class_name WeaponDef
extends ContentDef
## How a weapon wears and, for a gun, how it shoots. From content/weapons, one for each item of
## the category `weapon`: `weapon.pistol` belongs to `item.pistol`. The melee movesets stay in
## content/tuning/combat.json, and `moves` says how a weapon differs from one of them. See
## docs/features/weapons.md.

const MELEE: StringName = &"melee"
const GUN: StringName = &"gun"
## The numbers of a move that each factor in `moves` changes.
const SHAPES: Dictionary[String, Array] = {
	"damage": ["damage"],
	"seconds": ["windup_seconds", "recovery_seconds"],
	"reach": ["reach_m"],
	"arc": ["arc_degrees"],
	"stagger": ["stagger"],
	"knockback": ["knockback_m"],
	"stamina": ["stamina"],
}

var kind: StringName = MELEE
## Hits or shots until it is broken.
var durability: float = 100.0
## Items that repair it from broken to new, with their numbers.
var repair: Dictionary = {}
## From 1, picked up anywhere, to 4, made with care or taken from soldiers.
var tier: int = 1
## The moveset it is `like`, a damage `type` of its own, and factors named in SHAPES.
var moves: Dictionary = {}
## Share of its melee damage. Below 1 for a gun, which is a poor club.
var melee_damage: float = 1.0

# --- Guns

## The item it is loaded with.
var ammo: StringName = &""
var magazine: int = 1
var fire_seconds: float = 0.3
var reload_seconds: float = 1.5
## Loads one round after the other, and can be interrupted between them.
var reload_single: bool = false
## Launches this instead of shooting, such as &"throwable.flare".
var launches: StringName = &""
## Damage of one pellet, up to `near_m`. It falls to `far_damage` of that at `range_m`.
var damage: float = 0.0
var damage_type: StringName = DamageInfo.PIERCE
var pellets: int = 1
var near_m: float = 0.0
var range_m: float = 0.0
var far_damage: float = 1.0
## Bodies that a shot goes through before it stops.
var pierces: int = 0
## To each side, when aimed calmly.
var spread_degrees: float = 0.0
## Spread that a shot adds, as a share of the spread of a hasty aim.
var recoil: float = 0.5
var stagger: float = 0.0
var knockback_m: float = 0.0
## Chance to find the round again where it ended.
var recover_chance: float = 0.0
var noise: StringName = &""
var sound: StringName = &""
var effect: StringName = &""
var shake: float = 0.0
var hit_stop_seconds: float = 0.0


## The definition for an item, or null when it is not a weapon.
static func of(stack: ItemStack) -> WeaponDef:
	if stack == null:
		return null
	var weapon_id: StringName = StringName(String(stack.item_id).replace("item.", "weapon."))
	if not Content.weapons.has(weapon_id):
		return null
	return Content.weapons.get_def(weapon_id) as WeaponDef


func is_gun() -> bool:
	return kind == GUN


## The factors in `moves`, by the numbers they change.
func shape() -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for factor: String in SHAPES:
		if moves.has(factor):
			for key: String in SHAPES[factor]:
				result[key] = moves[factor] as float
	return result


## Damage of one pellet after a flight of this length.
func damage_at(metres: float) -> float:
	if range_m <= near_m:
		return damage
	var share: float = clampf((metres - near_m) / (range_m - near_m), 0.0, 1.0)
	return damage * lerpf(1.0, far_damage, share)
