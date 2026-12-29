class_name EndingDef
extends ContentDef
## One way a run can end, or an epilogue that several endings share. From content/endings.

const KIND: StringName = &"endings"
const EPILOGUE: StringName = &"epilogue"
const PREFIX: String = "ending."

var role: StringName = &"ending"
var title_key: StringName = &""
var escaped: bool = false
var resume: bool = false
var order: int = 0
var slides: Array[Dictionary] = []
## The slides in a form that is easier to use.
var pages: Array[EndingSlide] = []


## `Events.progress.ending_reached` names endings without the prefix.
static func short(ending_id: StringName) -> StringName:
	return StringName(String(ending_id).trim_prefix(PREFIX))


## The definition for a short name, or null, because not every ending needs one.
static func find(short_id: StringName) -> EndingDef:
	var full: StringName = StringName(PREFIX + short(short_id))
	var registry: ContentRegistry = Content.registry(KIND)
	return registry.get_def(full) as EndingDef if registry.has(full) else null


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
