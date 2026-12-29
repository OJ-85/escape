class_name SignalBroadcast
extends RefCounted
## What has gone out over the mast so far: three reels of evidence, one after the other. Pure
## arithmetic over in-game minutes. The feed line to the mast trips at fixed points on the way.

signal reel_sent(index: int)
signal feed_tripped

## In the order in which they are sent. Text keys are `signal.reel.<name>`.
const REELS: Array[StringName] = [&"orders", &"ledger", &"tape"]

## The reel that is loaded, or that has to be loaded next. Past the last one when all are sent.
var reel: int = 0
var is_loaded: bool = false
## Of the present reel, already sent.
var minutes: float = 0.0
var is_feed_up: bool = true

var _trips: int = 0
var _tuning: TuningTable = Content.tuning(&"signal")


func is_sent() -> bool:
	return reel >= REELS.size()


func reel_minutes() -> float:
	return _tuning.number("broadcast.reel_minutes")


## Of the present reel, from 0 to 1.
func reel_share() -> float:
	return 0.0 if is_sent() else minutes / reel_minutes()


## Of everything, from 0 to 1.
func share() -> float:
	return (reel + reel_share()) / REELS.size()


## Minutes on the air that are still needed.
func minutes_left() -> float:
	return (REELS.size() - reel) * reel_minutes() - minutes


## Puts the next reel on. Returns false when there is none to put on.
func load_reel() -> bool:
	if is_loaded or is_sent():
		return false
	is_loaded = true
	return true


func reset_feed() -> void:
	is_feed_up = true


## Time on the air. Call it only while nothing else is in the way.
func advance(on_air: float) -> void:
	if not is_loaded or not is_feed_up or is_sent():
		return
	minutes += on_air
	var trips_at: Array[float] = _tuning.numbers("feed.trips_at")
	if _trips < trips_at.size() and share() >= trips_at[_trips]:
		_trips += 1
		is_feed_up = false
		feed_tripped.emit()
	if minutes >= reel_minutes():
		var done: int = reel
		reel += 1
		minutes = 0.0
		is_loaded = false
		reel_sent.emit(done)


func save_state() -> Dictionary:
	return {
		"reel": reel,
		"loaded": is_loaded,
		"minutes": minutes,
		"feed": is_feed_up,
		"trips": _trips,
	}


func load_state(state: Dictionary) -> void:
	reel = int(state["reel"] as float)
	is_loaded = state["loaded"] as bool
	minutes = state["minutes"] as float
	is_feed_up = state["feed"] as bool
	_trips = int(state["trips"] as float)
