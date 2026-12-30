class_name GuideEntryDef
extends ContentDef
## An entry of the field guide, from content/guide. Items need none: theirs come from the item
## definitions. See docs/features/guide.md.

const KIND: StringName = &"guide"
const BASICS: StringName = &"basics"
## An enemy with one of these tags is studied by bringing down a single one.
const BIG: Array[StringName] = [&"boss", &"heavy"]

var chapter: StringName = &""
var order: int = 0
var title_key: StringName = &""
var text_key: StringName = &""
var tip_key: StringName = &""
var enemies: Array[StringName] = []
var stands: bool = false
var actions: Array[StringName] = []


static func by_id(entry_id: StringName) -> GuideEntryDef:
	return Content.registry(KIND).get_def(entry_id) as GuideEntryDef


static func of_chapter(chapter_id: StringName) -> Array[GuideEntryDef]:
	var result: Array[GuideEntryDef] = []
	for def: ContentDef in Content.registry(KIND).all():
		var entry: GuideEntryDef = def as GuideEntryDef
		if entry.chapter == chapter_id:
			result.append(entry)
	result.sort_custom(func(a: GuideEntryDef, b: GuideEntryDef) -> bool: return a.order < b.order)
	return result


## The entry about an enemy, or null.
static func about(enemy_id: StringName) -> GuideEntryDef:
	for def: ContentDef in Content.registry(KIND).all():
		if enemy_id in (def as GuideEntryDef).enemies:
			return def as GuideEntryDef
	return null


## The enemy in the picture, whose numbers are shown. Null for an entry about something else.
func enemy() -> EnemyDef:
	return null if enemies.is_empty() else Content.enemies.get_def(enemies[0]) as EnemyDef


## How many have to fall before the numbers are known.
func kills_to_study() -> int:
	var is_big: bool = BIG.any(func(tag: StringName) -> bool: return enemy().has_tag(tag))
	return Content.tuning(KIND).integer("studied.big" if is_big else "studied.usual")
