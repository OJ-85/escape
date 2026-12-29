class_name EndingResolver
extends RefCounted
## Picks the slides of an ending from what the player did.


static func resolve(
	ending: EndingDef, epilogues: Array[EndingDef], outcome: EscapeOutcome
) -> Array[EndingSlide]:
	var result: Array[EndingSlide] = []
	if ending == null:
		return result
	var sources: Array[EndingDef] = [ending]
	if ending.escaped:
		sources.append_array(epilogues)
	for source: EndingDef in sources:
		for slide: EndingSlide in source.pages:
			if slide.fits(outcome):
				result.append(slide)
	return result
