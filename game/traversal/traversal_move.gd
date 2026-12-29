class_name TraversalMove
extends RefCounted
## One planned move: where it goes, how long it takes and what it costs. Or, when `refusal` is
## set, why there is no such move here.

const VAULT: StringName = &"vault"
const JUMP: StringName = &"jump"
const SLIDE: StringName = &"slide"
const CLIMB: StringName = &"climb"
const MANTLE: StringName = &"mantle"
const ZIPLINE: StringName = &"zipline"
const DROP: StringName = &"drop"
const ROLL: StringName = &"roll"
const GRAPPLE: StringName = &"grapple"

## There is nothing to cross. The player may simply have pressed too early.
const NOTHING: StringName = &"nothing"
const TOO_WIDE: StringName = &"too_wide"
const TOO_THICK: StringName = &"too_thick"
const BLOCKED: StringName = &"blocked"
const TIRED: StringName = &"tired"
const NO_GROUND: StringName = &"no_ground"
const NO_HOLD: StringName = &"no_hold"
const NO_LINE: StringName = &"no_line"

var kind: StringName = &""
var refusal: StringName = &""
var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var level_from: Layers.Level = Layers.Level.STREET
var level_to: Layers.Level = Layers.Level.STREET
var seconds: float = 0.0
var stamina: float = 0.0


static func refused(kind_wanted: StringName, why: StringName, at: Vector2) -> TraversalMove:
	var move: TraversalMove = TraversalMove.new()
	move.kind = kind_wanted
	move.refusal = why
	move.from = at
	move.to = at
	return move


## A move on one level. Moves between levels set `level_to` afterwards.
static func create(
	move_kind: StringName, start: Vector2, end: Vector2, level: Layers.Level
) -> TraversalMove:
	var tuning: TuningTable = Content.tuning(&"traversal")
	var move: TraversalMove = TraversalMove.new()
	move.kind = move_kind
	move.from = start
	move.to = end
	move.level_from = level
	move.level_to = level
	var values: Dictionary = tuning.table(move_kind)
	if values.has("stamina"):
		move.stamina = tuning.number("%s.stamina" % move_kind)
	if values.has("speed_mps"):
		var speed: float = Units.m(tuning.number("%s.speed_mps" % move_kind))
		var least: float = tuning.number("%s.min_seconds" % move_kind)
		move.seconds = maxf(start.distance_to(end) / speed, least)
	elif values.has("seconds"):
		move.seconds = tuning.number("%s.seconds" % move_kind)
	return move


func is_possible() -> bool:
	return refusal == &""


func direction() -> Vector2:
	return from.direction_to(to)


func changes_level() -> bool:
	return level_from != level_to
