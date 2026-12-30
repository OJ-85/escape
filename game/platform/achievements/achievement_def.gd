class_name AchievementDef
extends ContentDef
## One achievement, from content/achievements. See docs/features/steam.md.

const KIND: StringName = &"achievements"
const PREFIX: String = "achievement."

var name_key: StringName = &""
var text_key: StringName = &""
## Hidden ones do not tell how they are earned, because that would tell the story.
var secret: bool = false
## Asset ID of the picture on the badge.
var picture: StringName = &""
var order: int = 0
## What it counts, such as &"kill". Empty when `when` alone decides.
var on: StringName = &""
## Which of them count: IDs, or patterns such as "quest.side.*". Empty means all.
var only: Array[String] = []
var count: int = 1
## The same one twice counts once.
var distinct: bool = false
## Story conditions that must hold as well.
var when: Array[Dictionary] = []


static func all() -> Array[AchievementDef]:
	var result: Array[AchievementDef] = []
	result.assign(Content.registry(KIND).all())
	result.sort_custom(func(a: AchievementDef, b: AchievementDef) -> bool: return a.order < b.order)
	return result


## The name at the store. It must never change once the achievement is published.
static func api_name(achievement_id: StringName) -> String:
	return String(achievement_id).trim_prefix(PREFIX).to_upper()


func wants(event: StringName, what: StringName) -> bool:
	if event != on:
		return false
	return (
		only.is_empty()
		or only.any(func(pattern: String) -> bool: return String(what).match(pattern))
	)


## Whether telling it the same thing again does no harm, so that older runs can catch up.
func can_catch_up() -> bool:
	return when.is_empty() and (distinct or count == 1)
