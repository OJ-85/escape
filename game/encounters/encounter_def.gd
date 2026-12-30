class_name EncounterDef
extends ContentDef
## Something the player may run into on the road, from content/encounters.
## See docs/features/encounters.md.

## Region words such as &"millrace". Empty means everywhere.
var regions: Array[StringName] = []
## From this day on it also appears outside its regions. 0 means never.
var elsewhere_from_day: int = 0
var min_day: int = 1
var weight: float = 1.0
## First and last hour of the clock in which it may be set up.
var from_hour: float = 6.5
var to_hour: float = 20.5
## Conditions as in quests.
var when: Array[Dictionary] = []
## Happens at most once in a run, as soon as the player has come close.
var once: bool = false
## Said when the player comes close.
var hint_key: StringName = &""
var speaker_key: StringName = &""
## In-game minutes until those who wait give up.
var minutes: float = 240.0
## Smoke that shows from far away where this is: {"colour", "seen_key"}. Such an encounter lies
## farther off, and what belongs to it comes into the world when the player gets near.
var smoke: Dictionary = {}
var pieces: Array[Dictionary] = []


func is_open(day: int, region: StringName, hour: float) -> bool:
	if day < min_day or hour < from_hour or hour > to_hour:
		return false
	if regions.is_empty() or region in regions:
		return true
	return elsewhere_from_day > 0 and day >= elsewhere_from_day


func is_far() -> bool:
	return not smoke.is_empty()


## The pieces that are there from the start, with an empty name, or those that an effect calls.
func pieces_of(group: String) -> Array[Dictionary]:
	return pieces.filter(func(piece: Dictionary) -> bool: return piece.get("group", "") == group)
