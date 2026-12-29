class_name EscapeOutcome
extends RefCounted
## How a run ended. The ending is shown after the world is gone, so everything it needs is
## written down here in the moment it is decided.

## What became of Operation Cauterize in a game without a deadline: it was never flown.
const OPEN: StringName = &"open"

## The latest one. The ending screen reads it.
static var last: EscapeOutcome = null

## Without the prefix, such as &"ash".
var ending_id: StringName = &""
var day: int = 1
## The player had enough Pallor in them to carry it outside.
var is_carrier: bool = false
var cauterize: StringName = CauterizeClock.LANDS
var survivors: Array[StringName] = []
var slides: Array[EndingSlide] = []


static func capture(ending: StringName, escape: EscapeSystem) -> EscapeOutcome:
	var outcome: EscapeOutcome = EscapeOutcome.new()
	outcome.ending_id = ending
	outcome.day = GameClock.day()
	outcome.cauterize = fate_of(escape.clock)
	outcome.survivors = escape.survivors()
	var load_meter: MeterComponent = MeterComponent.of(StoryRule.player(), &"viral_load")
	if load_meter != null:
		var limit: float = Content.tuning(&"escape").number("carrier_load")
		outcome.is_carrier = load_meter.value >= limit
	outcome.resolve()
	return outcome


## The outcome that belongs to an ending. A bare one when nothing was captured for it.
static func of_ending(ending: StringName) -> EscapeOutcome:
	if last != null and last.ending_id == ending:
		return last
	var outcome: EscapeOutcome = EscapeOutcome.new()
	outcome.ending_id = ending
	outcome.day = GameClock.day()
	outcome.resolve()
	return outcome


static func fate_of(clock: CauterizeClock) -> StringName:
	return clock.fate() if clock.is_running() or clock.is_stopped else OPEN


func resolve() -> void:
	slides = EndingResolver.resolve(EndingDef.find(ending_id), EndingDef.epilogues(), self)
