class_name DenLayout
extends RefCounted
## What differs in the inside of a den from run to run. A map has a `den_heart` in each place
## where the heart may lie, named by `spot`, and the seed picks one. The others become bloom.
## A marker with `only=<spot>`, or several joined by commas, is there with those spots alone.


## The names of the places where the heart may lie. Empty in the den of a boss.
static func spots(location: MapLocation) -> Array[String]:
	var found: Array[String] = []
	for marker: MapMarker in location.markers(&"den_heart"):
		found.append(marker.text("spot"))
	found.sort()
	return found


## Where the heart lies in this run. It follows from the seed, so it is never saved.
static func spot_in_run(den_id: StringName, location: MapLocation) -> String:
	var all: Array[String] = spots(location)
	if all.is_empty():
		return ""
	return all[Rng.fixed(&"den_heart", den_id).randi_range(0, all.size() - 1)]


## The level below of a map as it is with the heart in one spot. The map also has a bit of
## street, because the map checks start at an exit. That is left out. The parts of the map
## itself are shared by everybody who loads it, so they are never changed.
static func below(location: MapLocation, spot: String) -> Array[MapPart]:
	var result: Array[MapPart] = []
	for part: MapPart in location.parts:
		if part.level != Layers.Level.BELOW:
			continue
		var own: MapPart = part.duplicate() as MapPart
		var markers: Array[Dictionary] = []
		for data: Dictionary in part.markers:
			var props: Dictionary = data["props"]
			if not is_there(props, spot):
				continue
			if data["type"] == &"den_heart" and (props.get("spot", "") as String) != spot:
				data = data.duplicate()
				data["type"] = &"den_growth"
			markers.append(data)
		own.markers = markers
		result.append(own)
	return result


static func is_there(props: Dictionary, spot: String) -> bool:
	return not props.has("only") or spot in (props["only"] as String).split(",")


## The marker of a type whose `key` has a value, or null.
static func find(location: MapLocation, type: StringName, key: String, value: String) -> MapMarker:
	for marker: MapMarker in location.markers(type):
		if marker.text(key) == value:
			return marker
	return null
