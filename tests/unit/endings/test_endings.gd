extends GutTest
## Every combination of who got out, what they carry and what became of Cauterize has its own
## written epilogue, and everything written fits the screen and has a picture.

const FATES: Array[StringName] = [
	CauterizeClock.LANDS, CauterizeClock.DELAYED, CauterizeClock.STOPPED, EscapeOutcome.OPEN
]
const CROWDS: Array[int] = [0, 1, 2, 5, 6, 9]
## The epilogues of which every escape shows exactly one slide, or two for the middle one.
const SHARED: Dictionary[StringName, int] = {
	&"ending.epilogue_company": 1, &"ending.epilogue": 2, &"ending.epilogue_last": 1
}


func _outcome(carrier: bool, fate: StringName, crowd: int) -> EscapeOutcome:
	var outcome: EscapeOutcome = EscapeOutcome.new()
	outcome.is_carrier = carrier
	outcome.cauterize = fate
	for index: int in crowd:
		outcome.survivors.append(StringName("npc.test.%d" % index))
	return outcome


func _outcomes() -> Array[EscapeOutcome]:
	var result: Array[EscapeOutcome] = []
	for carrier: bool in [false, true]:
		for fate: StringName in FATES:
			for crowd: int in CROWDS:
				result.append(_outcome(carrier, fate, crowd))
	return result


## Without the samples, which are no part of the game.
func _all() -> Array[EndingDef]:
	var result: Array[EndingDef] = []
	for def: ContentDef in Content.registry(EndingDef.KIND).all():
		if not String(def.id).begins_with("ending.samples."):
			result.append(def as EndingDef)
	return result


func _fitting(def: EndingDef, outcome: EscapeOutcome) -> Array[EndingSlide]:
	return def.pages.filter(func(slide: EndingSlide) -> bool: return slide.fits(outcome))


func test_every_combination_has_its_own_last_page() -> void:
	var pages: Dictionary[StringName, String] = {}
	for outcome: EscapeOutcome in _outcomes():
		for id: StringName in SHARED:
			var def: EndingDef = Content.registry(EndingDef.KIND).get_def(id) as EndingDef
			var fitting: Array[EndingSlide] = _fitting(def, outcome)
			var about: String = (
				"%s: carrier %s, %s, %d saved"
				% [id, outcome.is_carrier, outcome.cauterize, outcome.survivors.size()]
			)
			assert_eq(fitting.size(), SHARED[id], about)
			if id == &"ending.epilogue_last" and not fitting.is_empty():
				var is_alone: bool = outcome.survivors.is_empty()
				pages[fitting[0].text_key] = (
					"%s %s %s" % [outcome.is_carrier, outcome.cauterize, is_alone]
				)
	assert_eq(pages.size(), 16, "two times four times two")


func test_the_last_page_comes_last() -> void:
	var last: EndingDef = EndingDef.epilogues().back() as EndingDef
	assert_eq(last.id, &"ending.epilogue_last")


func test_every_ending_says_something_whatever_happened() -> void:
	for def: EndingDef in _all():
		for outcome: EscapeOutcome in _outcomes():
			if def.role != EndingDef.EPILOGUE:
				assert_gt(_fitting(def, outcome).size(), 1, String(def.id))


func test_staying_tells_of_the_planes() -> void:
	var stay: EndingDef = EndingDef.find(&"stay")
	assert_false(stay.escaped, "nobody got out, so there is no epilogue")
	for fate: StringName in FATES:
		var keys: Array = _fitting(stay, _outcome(true, fate, 0)).map(
			func(slide: EndingSlide) -> StringName: return slide.text_key
		)
		assert_has(keys, StringName("ending.stay.%s" % fate))


func test_a_run_without_a_deadline_has_no_planes() -> void:
	var clock: CauterizeClock = CauterizeClock.new()
	assert_eq(EscapeOutcome.fate_of(clock), CauterizeClock.LANDS)
	Content.tuning(&"escape").override("cauterize.enabled", 0.0)
	assert_eq(EscapeOutcome.fate_of(clock), EscapeOutcome.OPEN)
	clock.is_stopped = true
	assert_eq(EscapeOutcome.fate_of(clock), CauterizeClock.STOPPED)
	Content.tuning(&"escape").clear_overrides()


func _height(text_key: StringName, size_name: String) -> float:
	var font: Font = ThemeDB.get_project_theme().default_font
	var size: int = Content.tuning(&"ui").integer("subtitles.size." + size_name)
	return (
		font
		. get_multiline_string_size(
			Localization.text(text_key),
			HORIZONTAL_ALIGNMENT_LEFT,
			EndingSlidesScreen.WIDTH,
			size + EndingSlidesScreen.LARGER
		)
		. y
	)


## Pages do not jump at the usual size. At the largest, one more line may cover the picture.
func test_every_page_is_written_and_fits() -> void:
	for def: EndingDef in _all():
		for slide: EndingSlide in def.pages:
			var key: StringName = slide.text_key
			assert_true(Localization.has_key(key), key)
			assert_lte(_height(key, "medium"), EndingSlidesScreen.TEXT_HEIGHT, key)
			assert_lte(_height(key, "large"), EndingSlidesScreen.TEXT_HEIGHT * 4.0 / 3.0, key)


## A slide without one shows the drawn skyline.
func test_every_picture_that_is_named_exists() -> void:
	for def: EndingDef in _all():
		for slide: EndingSlide in def.pages:
			var is_there: bool = slide.image == &"" or Assets.has(slide.image)
			assert_true(is_there, "%s names a picture that exists" % slide.text_key)
