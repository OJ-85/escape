class_name DialogueRunner
extends RefCounted
## Walks through a conversation: which line is said, what can be answered, what follows.
## Knows nothing about the screen, so the radio and tests use it too.

const END: StringName = &"end"
const CHOSEN_FLAG: String = "chosen."
## More steps than this without a line or a choice mean that a conversation runs in circles.
const MAX_SILENT_STEPS: int = 64

var def: DialogueDef = null
## The line being said. Stays while the player chooses an answer.
var line: Dictionary = {}
## What can be answered now. Empty while there is more to say.
var choices: Array[Dictionary] = []
var is_over: bool = true

var _node: Dictionary = {}
var _lines: Array[Dictionary] = []
var _index: int = 0
## Conversations to go back to after a topic, each {"def", "node"}.
var _returns: Array[Dictionary] = []
var _silent_steps: int = 0


func begin(dialogue: DialogueDef) -> void:
	is_over = false
	_returns.clear()
	_silent_steps = 0
	_open(dialogue)


## Goes on after a line. Does nothing while an answer is needed.
func advance() -> void:
	if is_over or not choices.is_empty():
		return
	_silent_steps = 0
	_index += 1
	_say()


func choose(index: int) -> void:
	if index < 0 or index >= choices.size():
		return
	var choice: Dictionary = choices[index]
	choices = []
	_silent_steps = 0
	if choice.has("topic"):
		_returns.append({"def": def, "node": _node})
		_open(choice["topic"] as DialogueDef)
		return
	if choice.get("once", false):
		_quests_set(_flag_of(choice))
	_apply(choice.get("effects", []) as Array)
	_go(StringName(choice["to"] as String))


## Who says the line, or empty when it only describes something.
func speaker() -> StringName:
	if line.get("narration", false):
		return &""
	return StringName(line.get("speaker", def.npc) as String)


## The answer that ends the conversation without any consequence, or -1.
func leaving_choice() -> int:
	for index: int in choices.size():
		var choice: Dictionary = choices[index]
		if choice.get("to", "") == String(END) and not choice.has("effects"):
			return index
	return -1


func _open(dialogue: DialogueDef) -> void:
	def = dialogue
	_go(_first_way(dialogue.start))


func _go(node_id: StringName) -> void:
	_silent_steps += 1
	if _silent_steps > MAX_SILENT_STEPS:
		push_error("%s runs in circles at %s" % [def.id, node_id])
		_returns.clear()
		node_id = END
	if node_id == END:
		_finish()
		return
	_node = def.node(node_id)
	if _node.is_empty():
		push_error("%s has no node %s" % [def.id, node_id])
		_finish()
		return
	_apply(_node.get("effects", []) as Array)
	_lines.clear()
	for each: Dictionary in _node.get("lines", []):
		if StoryRules.all_met(each.get("when", []) as Array):
			_lines.append(each)
	_index = 0
	_say()


## Shows the current line. After the last one come the answers, or else the next node.
func _say() -> void:
	if _index < _lines.size():
		line = _lines[_index]
	if _index >= _lines.size() - 1:
		choices = _open_choices()
	if choices.is_empty() and _index >= _lines.size():
		_go(_first_way(_node.get("next", []) as Array))


func _open_choices() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _node.get("topics", false):
		for topic: DialogueDef in DialogueDef.topics_of(def.npc):
			result.append({"text_key": String(topic.topic_key), "topic": topic})
	for choice: Dictionary in _node.get("choices", []):
		var is_spent: bool = choice.get("once", false) and _quests_has(_flag_of(choice))
		if not is_spent and StoryRules.all_met(choice.get("when", []) as Array):
			result.append(choice)
	return result


## A topic leads back to where it was asked. The rest ends for good.
func _finish() -> void:
	if _returns.is_empty():
		is_over = true
		choices = []
		return
	var back: Dictionary = _returns.pop_back()
	def = back["def"]
	_node = back["node"]
	_lines.clear()
	_index = 0
	choices = _open_choices()
	if choices.is_empty():
		_go(_first_way(_node.get("next", []) as Array))


func _first_way(ways: Array) -> StringName:
	for way: Dictionary in ways:
		if StoryRules.all_met(way.get("when", []) as Array):
			return StringName(way["to"] as String)
	return END


## Quests normally look at the world while the game runs, which it does not do now.
func _apply(effects: Array) -> void:
	if effects.is_empty():
		return
	StoryRules.apply_all(effects)
	var quests: QuestLog = QuestLog.current(StoryRule.tree())
	if quests != null:
		quests.refresh()


func _flag_of(choice: Dictionary) -> StringName:
	return StringName(CHOSEN_FLAG + (choice["text_key"] as String))


func _quests_has(flag: StringName) -> bool:
	var quests: QuestLog = QuestLog.current(StoryRule.tree())
	return quests != null and quests.has_flag(flag)


func _quests_set(flag: StringName) -> void:
	var quests: QuestLog = QuestLog.current(StoryRule.tree())
	if quests != null:
		quests.set_flag(flag)
