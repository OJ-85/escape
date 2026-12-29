class_name Units
extends RefCounted
## World scale. Data files and design documents use metres; scenes use world units.

const PER_METRE: float = 32.0
## Art is authored at 128 pixels per metre, so sprites are drawn at this scale.
const ART_SCALE: float = PER_METRE / 128.0


static func m(metres: float) -> float:
	return metres * PER_METRE


static func to_metres(units: float) -> float:
	return units / PER_METRE
