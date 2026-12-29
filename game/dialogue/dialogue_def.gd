class_name DialogueDef
extends ContentDef
## A conversation from content/dialogue: nodes with lines, choices and effects.
## See docs/features/dialogue.md.

const TALK: StringName = &"talk"
const TOPIC: StringName = &"topic"
const RADIO: StringName = &"radio"
const KIND: StringName = &"dialogue"

var npc: StringName = &""
var mode: StringName = TALK
var when: Array[Dictionary] = []
var priority: int = 0
var topic_key: StringName = &""
var start: Array[Dictionary] = []
var nodes: Array[Dictionary] = []


static func find(dialogue_id: StringName) -> DialogueDef:
	return Content.registry(KIND).get_def(dialogue_id) as DialogueDef


## What someone wants to talk about now, or null: the usable conversation with the highest
## priority. So a quest adds a file instead of editing the character's usual conversation.
static func opener_of(npc_id: StringName) -> DialogueDef:
	var best: DialogueDef = null
	for def: DialogueDef in _usable(npc_id, TALK):
		if best == null or def.priority > best.priority:
			best = def
	return best


## Topics to offer inside a conversation, the highest priority first.
static func topics_of(npc_id: StringName) -> Array[DialogueDef]:
	var result: Array[DialogueDef] = _usable(npc_id, TOPIC)
	result.sort_custom(
		func(a: DialogueDef, b: DialogueDef) -> bool:
			return (
				a.priority > b.priority if a.priority != b.priority else String(a.id) < String(b.id)
			)
	)
	return result


func node(node_id: StringName) -> Dictionary:
	for data: Dictionary in nodes:
		if data["id"] == String(node_id):
			return data
	return {}


static func _usable(npc_id: StringName, wanted: StringName) -> Array[DialogueDef]:
	var result: Array[DialogueDef] = []
	for each: ContentDef in Content.registry(KIND).all():
		var def: DialogueDef = each as DialogueDef
		if def.npc == npc_id and def.mode == wanted and StoryRules.all_met(def.when):
			result.append(def)
	return result
