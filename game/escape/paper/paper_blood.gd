class_name PaperBlood
extends RefCounted
## The blood test at Checkpoint 9. What comes of it depends on the Viral Load of the player,
## on what they hand over and on who is watching their hands.

enum Result { CLEAN, SWAPPED, POSITIVE, EYES, NOTICED }

const SAMPLE: StringName = &"item.blood_sample"


## `gives_sample` is true for the vial of somebody else's blood, false for the own arm.
static func judge(viral_load: float, gives_sample: bool, is_suspected: bool) -> Result:
	var tuning: TuningTable = Content.tuning(&"paper")
	# No vial helps somebody whose eyes have turned.
	if viral_load >= tuning.number("blood.eyes_from"):
		return Result.EYES
	if gives_sample:
		return Result.NOTICED if is_suspected else Result.SWAPPED
	return Result.CLEAN if viral_load < tuning.number("blood.clean_below") else Result.POSITIVE


static func passes(result: Result) -> bool:
	return result in [Result.CLEAN, Result.SWAPPED]


## Whether the player could pass as they are, with their own blood or a vial they carry.
static func can_pass() -> bool:
	var inventory: InventoryComponent = StoryRule.inventory()
	if inventory == null:
		return false
	var has_sample: bool = inventory.count_of(SAMPLE) > 0
	return (
		passes(judge(load_of_player(), false, false))
		or (has_sample and passes(judge(load_of_player(), true, false)))
	)


static func load_of_player() -> float:
	var meter: MeterComponent = MeterComponent.of(StoryRule.player(), &"viral_load")
	return meter.value if meter != null else 0.0
