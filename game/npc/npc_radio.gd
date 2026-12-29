class_name NpcRadio
extends Node
## Radio messages: conversations of the mode `radio` that play as subtitles while the game goes
## on. One at a time, in the order they were sent. A world system.

const GROUP: StringName = &"npc_radio"
const STATIC: StringName = &"sfx.radio.static"
const SPEECH: StringName = &"sfx.radio.speech"

## What has been said, oldest first, each {"npc", "text_key", "day"}. For the journal.
var history: Array[Dictionary] = []

## Messages that wait, the running one first. It starts over when a save is loaded.
var _queue: Array[StringName] = []
var _runner: DialogueRunner = null
var _seconds_left: float = 0.0
var _tuning: TuningTable = Content.tuning(&"npc")


static func current(tree: SceneTree) -> NpcRadio:
	return tree.get_first_node_in_group(GROUP) as NpcRadio


## How long a line stays, from its length.
static func reading_seconds(text_key: StringName) -> float:
	var tuning: TuningTable = Content.tuning(&"npc")
	var length: int = Localization.text(text_key).length()
	return maxf(
		length / tuning.number("line.characters_per_second"), tuning.number("line.minimum_seconds")
	)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(&"radio", save_state, load_state)


func _process(delta: float) -> void:
	if GameFlow.state != GameFlow.State.PLAYING:
		return
	_seconds_left -= delta
	if _seconds_left > 0.0:
		return
	if _runner != null:
		_runner.advance()
		_continue()
	elif not _queue.is_empty():
		_runner = DialogueRunner.new()
		_runner.begin(DialogueDef.find(_queue[0]))
		StoryEvents.bus().conversation_started.emit(_queue[0])
		Services.audio.play_ui(&"sfx.radio.tune")
		_continue()


func send(dialogue_id: StringName) -> void:
	if not Content.registry(DialogueDef.KIND).has(dialogue_id):
		push_error("There is no radio message %s" % dialogue_id)
		return
	if _queue.is_empty():
		_seconds_left = _tuning.number("radio.delay_seconds")
	_queue.append(dialogue_id)


## Ends what this voice is saying or was about to say, because the player has answered. What
## was not heard is in the journal, and its effects happen.
func hush(npc_id: StringName) -> void:
	var left: Array[StringName] = []
	for id: StringName in _queue:
		var def: DialogueDef = DialogueDef.find(id)
		if def.npc != npc_id:
			left.append(id)
			continue
		if _runner == null or id != _queue[0]:
			_say_unheard(DialogueRunner.new(), def)
		else:
			_runner.advance()
			_say_unheard(_runner)
			_runner = null
			get_tree().call_group(UiSubtitles.GROUP, &"clear")
		StoryEvents.bus().conversation_ended.emit(id)
	_queue = left
	_seconds_left = _tuning.number("radio.pause_seconds")


func is_busy() -> bool:
	return not _queue.is_empty()


func save_state() -> Dictionary:
	return {
		"queue": _queue.map(func(id: StringName) -> String: return String(id)),
		"history": history.duplicate(true),
	}


func load_state(state: Dictionary) -> void:
	_runner = null
	_queue.clear()
	for id: String in state["queue"]:
		if Content.registry(DialogueDef.KIND).has(StringName(id)):
			_queue.append(StringName(id))
	history.assign(state["history"] as Array)
	_seconds_left = _tuning.number("radio.delay_seconds")


func _continue() -> void:
	if _runner.is_over:
		var ended: StringName = _queue.pop_front()
		_runner = null
		_seconds_left = _tuning.number("radio.pause_seconds")
		Services.audio.play_ui(&"sfx.radio.off")
		StoryEvents.bus().conversation_ended.emit(ended)
		return
	var text_key: StringName = StringName(_runner.line["text_key"] as String)
	var speaker: StringName = _runner.speaker()
	var name_key: StringName = &""
	if speaker != &"":
		name_key = (Content.registry(&"npcs").get_def(speaker) as NpcDef).name_key
	_seconds_left = reading_seconds(text_key)
	Services.audio.play_ui(SPEECH)
	Events.ui.subtitle_requested.emit(name_key, text_key, _seconds_left)
	_remember(speaker, text_key)


func _say_unheard(runner: DialogueRunner, from_start: DialogueDef = null) -> void:
	if from_start != null:
		runner.begin(from_start)
	while not runner.is_over:
		_remember(runner.speaker(), StringName(runner.line["text_key"] as String))
		runner.advance()


func _remember(speaker: StringName, text_key: StringName) -> void:
	var entry: Dictionary = {
		"npc": String(speaker), "text_key": String(text_key), "day": GameClock.day()
	}
	history.append(entry)
	if history.size() > _tuning.integer("radio.history"):
		history.pop_front()
