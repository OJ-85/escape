class_name ViralMutationDef
extends ContentDef
## A change to the body that the player picks when Viral Load reaches a threshold, from
## content/mutations.

const KIND: StringName = &"mutations"

var name_key: StringName = &""
var desc_key: StringName = &""
## The state of ViralLoad that offers it, and below which it does nothing.
var state: StringName = &""
var effects: Dictionary = {}


static func find(mutation_id: StringName) -> ViralMutationDef:
	return Content.registry(KIND).get_def(mutation_id) as ViralMutationDef


static func offered_by(state_id: StringName) -> Array[ViralMutationDef]:
	var result: Array[ViralMutationDef] = []
	for def: ContentDef in Content.registry(KIND).all():
		if (def as ViralMutationDef).state == state_id:
			result.append(def as ViralMutationDef)
	return result
