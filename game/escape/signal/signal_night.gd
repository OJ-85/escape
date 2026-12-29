class_name SignalNight
extends NightConditions
## The longest night: the usual conditions of the night director, but all of its points go into
## infected and all of them come for the mast. The mode of the run counts by itself, because it
## scales the numbers of the director.

## A siren across the river draws part of the night away, and the Authority to it.
const DECOY: StringName = &"signal.decoy"


## The night at the mast. An early escape does not get an easy one.
static func on(usual: NightConditions) -> SignalNight:
	var night: SignalNight = SignalNight.new()
	night.day = maxi(usual.day, Content.tuning(&"signal").integer("siege.least_day"))
	night.region = usual.region
	night.heat = usual.heat
	night.viral_load = usual.viral_load
	return night


## Who allies keep away does not come.
func budget() -> float:
	var tuning: TuningTable = Content.tuning(&"signal")
	var points: float = super() * tuning.number("siege.budget_factor")
	var quests: QuestLog = QuestLog.current(Services.get_tree())
	if quests != null and quests.has_flag(&"signal.osei"):
		points *= tuning.number("siege.ally_factor")
	if quests != null and quests.has_flag(DECOY):
		points *= tuning.number("decoy.budget_factor")
	return minf(points, tuning.number("siege.maximum"))


## Every wave of the siege. The minutes count from nightfall and are squeezed into what is left
## of the dark. No events, because the mast brings enough of its own.
func plan(random: RandomNumberGenerator, from_minute: float) -> NightPlan:
	var all_events: Array[StringName] = []
	for def: ContentDef in Content.registry(&"night_events").all():
		all_events.append(def.id)
	var result: NightPlan = NightPlan.make(self, random, all_events)
	var night: float = dark_minutes()
	for wave: Dictionary in result.waves:
		var part: float = (wave["minute"] as float) / night
		wave["minute"] = lerpf(from_minute, night, part)
	return result


## From nightfall to dawn.
static func dark_minutes() -> float:
	var clock: TuningTable = Content.tuning(&"clock")
	var hours: float = clock.number("phase_start.dawn") - clock.number("phase_start.night")
	return fposmod(hours, GameClock.HOURS) * 60.0


## A night of the director in which nothing comes, so that only the siege does.
static func quiet(usual: NightConditions) -> NightPlan:
	var result: NightPlan = NightPlan.new()
	result.conditions = usual
	return result
