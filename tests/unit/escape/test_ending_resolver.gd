extends GutTest
## Every combination of the three modifiers gives the right slides, and every ending in the
## game has something to say for each of them.

const FATES: Array[StringName] = [
	CauterizeClock.LANDS, CauterizeClock.DELAYED, CauterizeClock.STOPPED
]
const MAE: StringName = &"npc.samples.mae"
const ABEL: StringName = &"npc.samples.abel"


func _outcome(carrier: bool, fate: StringName, saved: Array[StringName]) -> EscapeOutcome:
	var outcome: EscapeOutcome = EscapeOutcome.new()
	outcome.is_carrier = carrier
	outcome.cauterize = fate
	outcome.survivors = saved
	return outcome


func _combinations() -> Array[EscapeOutcome]:
	var result: Array[EscapeOutcome] = []
	for carrier: bool in [false, true]:
		for fate: StringName in FATES:
			for saved: Array in [[], [MAE], [ABEL], [MAE, ABEL]]:
				var who: Array[StringName] = []
				who.assign(saved)
				result.append(_outcome(carrier, fate, who))
	return result


func _ending(slides: Array, more: Dictionary = {}) -> EndingDef:
	var def: EndingDef = EndingDef.new()
	def.populate({"id": "ending.test", "escaped": true, "slides": slides}.merged(more, true))
	return def


func _keys(slides: Array[EndingSlide]) -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(slides.map(func(slide: EndingSlide) -> StringName: return slide.text_key))
	return result


func test_every_combination_of_modifiers() -> void:
	var ending: EndingDef = _ending(
		[{"text_key": "always"}, {"text_key": "mae", "survivor": String(MAE)}]
	)
	var shared: Array[EndingDef] = [
		_ending(
			[
				{"text_key": "clean", "carrier": false},
				{"text_key": "carrier", "carrier": true},
				{"text_key": "lands", "cauterize": ["lands"]},
				{"text_key": "late_or_never", "cauterize": ["delayed", "stopped"]},
				{"text_key": "alone", "survivors_max": 0},
				{"text_key": "one", "survivors_min": 1, "survivors_max": 1},
				{"text_key": "both", "survivors_min": 2},
				{"text_key": "sick_and_burned", "carrier": true, "cauterize": ["lands"]},
			],
			{"role": "epilogue"}
		)
	]
	var seen: Dictionary[Array, bool] = {}
	for outcome: EscapeOutcome in _combinations():
		var expected: Array[StringName] = [&"always"]
		if MAE in outcome.survivors:
			expected.append(&"mae")
		expected.append(&"carrier" if outcome.is_carrier else &"clean")
		var lands: bool = outcome.cauterize == CauterizeClock.LANDS
		expected.append(&"lands" if lands else &"late_or_never")
		expected.append([&"alone", &"one", &"both"][outcome.survivors.size()] as StringName)
		if outcome.is_carrier and lands:
			expected.append(&"sick_and_burned")
		var got: Array[StringName] = _keys(EndingResolver.resolve(ending, shared, outcome))
		assert_eq(got, expected)
		seen[got] = true
	# Delayed and stopped share a slide, so 24 combinations tell 16 stories.
	assert_eq(seen.size(), 16)


func test_only_an_escape_has_an_epilogue() -> void:
	var stayed: EndingDef = _ending([{"text_key": "a"}], {"escaped": false})
	var shared: Array[EndingDef] = [_ending([{"text_key": "b"}])]
	var outcome: EscapeOutcome = _outcome(false, CauterizeClock.LANDS, [])
	assert_eq(_keys(EndingResolver.resolve(stayed, shared, outcome)), [&"a"] as Array[StringName])
	assert_eq(EndingResolver.resolve(null, shared, outcome).size(), 0)


func test_every_ending_in_the_game_has_text_for_every_combination() -> void:
	for def: ContentDef in Content.registry(EndingDef.KIND).all():
		var ending: EndingDef = def as EndingDef
		if ending.role == EndingDef.EPILOGUE:
			continue
		for outcome: EscapeOutcome in _combinations():
			var slides: Array[EndingSlide] = EndingResolver.resolve(
				ending, EndingDef.epilogues(), outcome
			)
			# One of its own, and with an escape one for each modifier.
			assert_gte(slides.size(), 4 if ending.escaped else 1, String(ending.id))
