class_name RouteDef
extends ContentDef
## A way out of Calder, from content/routes. See docs/features/escape.md.

const KIND: StringName = &"routes"

var name_key: StringName = &""
var plan_key: StringName = &""
var order: int = 0
var known_when: Array[Dictionary] = []
var closed_when: Array[Dictionary] = []
var finale: StringName = &""
var ending: StringName = &""
var requirements: Array[Dictionary] = []
## The requirements in a form that is easier to use.
var needs: Array[RouteRequirement] = []


## Every route in the order of the board.
static func all() -> Array[RouteDef]:
	var result: Array[RouteDef] = []
	result.assign(Content.registry(KIND).all())
	result.sort_custom(
		func(a: RouteDef, b: RouteDef) -> bool:
			return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)
	)
	return result


static func find(route_id: StringName) -> RouteDef:
	return Content.registry(KIND).get_def(route_id) as RouteDef


func need(requirement_id: StringName) -> RouteRequirement:
	for requirement: RouteRequirement in needs:
		if requirement.id == requirement_id:
			return requirement
	return null


func _loaded() -> void:
	needs.assign(requirements.map(RouteRequirement.from_dict))
