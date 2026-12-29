class_name EndingDef
extends ContentDef
## One way a run can end, or an epilogue that several endings share. From content/endings.

const KIND: StringName = &"endings"
const EPILOGUE: StringName = &"epilogue"
const PREFIX: String = "ending."
const SAMPLES: String = "samples."

var role: StringName = &"ending"
var title_key: StringName = &""
var escaped: bool = false
var resume: bool = false
## Whether it is remembered beside the escapes, although nobody got out.
var remembered: bool = false
var order: int = 0
var slides: Array[Dictionary] = []
## The slides in a form that is easier to use.
var pages: Array[EndingSlide] = []


## `Events.progress.ending_reached` names endings without the prefix.
static func short(ending_id: StringName) -> StringName:
	return StringName(String(ending_id).trim_prefix(PREFIX))


## The definition for a short name, or null, because not every ending needs one.
static func find(ending_id: StringName) -> EndingDef:
	var full: StringName = StringName(PREFIX + short(ending_id))
	var registry: ContentRegistry = Content.registry(KIND)
	return registry.get_def(full) as EndingDef if registry.has(full) else null


## Every ending that is remembered over all runs: the routes as on the board, then the others.
static func ways_out() -> Array[EndingDef]:
	var result: Array[EndingDef] = []
	for route: RouteDef in RouteDef.all():
		var ending: EndingDef = find(route.ending)
		if ending != null and ending.is_way_out() and ending not in result:
			result.append(ending)
	for def: ContentDef in Content.registry(KIND).all():
		if (def as EndingDef).is_way_out() and def not in result:
			result.append(def as EndingDef)
	return result


func short_id() -> StringName:
	return short(id)


## Samples are for sandboxes, and an epilogue is no ending.
func is_way_out() -> bool:
	var is_sample: bool = String(id).begins_with(PREFIX + SAMPLES)
	return role != EPILOGUE and not is_sample and (escaped or remembered)


## What follows the slides of every escape.
static func epilogues() -> Array[EndingDef]:
	var result: Array[EndingDef] = []
	for def: ContentDef in Content.registry(KIND).all():
		if (def as EndingDef).role == EPILOGUE:
			result.append(def as EndingDef)
	result.sort_custom(
		func(a: EndingDef, b: EndingDef) -> bool:
			return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)
	)
	return result


func _loaded() -> void:
	pages.assign(slides.map(EndingSlide.from_dict))
