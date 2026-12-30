class_name AccessFlash
extends RefCounted
## How strongly light may flash, flicker and blink. For whatever changes its light suddenly.

const SETTING: StringName = &"setting.accessibility.flashes"
## Below this nothing may go on and off again in a quick row.
const CALM_BELOW: float = 0.5


## A factor for the strength of a flash or a flicker.
static func amount() -> float:
	return Settings.number(SETTING)


## Whether lamps that would blink should simply be on, or simply go out.
static func is_calm() -> bool:
	return amount() < CALM_BELOW
