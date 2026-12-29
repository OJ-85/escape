extends GutTest
## What is said, what can be answered and where a conversation goes.

const NPC: StringName = &"npc.test"

var quests: QuestLog = null
var runner: DialogueRunner = null


func before_each() -> void:
	Services.save.reset()
	GameClock.reset()
	quests = add_child_autofree(QuestLog.new()) as QuestLog
	runner = DialogueRunner.new()


func _add(id: StringName, nodes: Array, more: Dictionary = {}) -> DialogueDef:
	var def: DialogueDef = DialogueDef.new()
	var data: Dictionary = {
		"id": String(id), "npc": String(NPC), "start": [{"to": nodes[0]["id"]}], "nodes": nodes
	}
	def.populate(data.merged(more, true))
	Content.registry(DialogueDef.KIND).add(def)
	return def


func _line(text: String, more: Dictionary = {}) -> Dictionary:
	return {"text_key": text}.merged(more)


func _when(flag: String) -> Array:
	return [{"if": "flag", "flag": flag}]


func _said() -> String:
	return runner.line["text_key"] as String


func _answers() -> Array:
	return runner.choices.map(func(choice: Dictionary) -> String: return choice["text_key"])


func test_lines_then_answers_then_the_next_node() -> void:
	var nodes: Array = [
		{
			"id": "a",
			"lines": [_line("one"), _line("secret", {"when": _when("s")}), _line("two")],
			"choices":
			[
				{"text_key": "go", "to": "b", "effects": [{"do": "set_flag", "flag": "went"}]},
				{"text_key": "locked", "to": "end", "when": _when("s")},
				{"text_key": "bye", "to": "end"}
			]
		},
		{"id": "b", "lines": [_line("three", {"narration": true})], "next": [{"to": "end"}]}
	]
	runner.begin(_add(&"dialogue.test.plain", nodes))
	assert_eq(_said(), "one")
	assert_eq(runner.speaker(), NPC)
	assert_eq(_answers(), [], "there is more to say")
	runner.advance()
	assert_eq(_said(), "two")
	assert_eq(_answers(), ["go", "bye"])
	assert_eq(runner.leaving_choice(), 1)
	runner.advance()
	assert_eq(_said(), "two", "an answer is needed")
	runner.choose(0)
	assert_true(quests.has_flag(&"went"))
	assert_eq(_said(), "three")
	assert_eq(runner.speaker(), &"")
	runner.advance()
	assert_true(runner.is_over)


func test_an_answer_that_works_once() -> void:
	var ask: Dictionary = {"text_key": "ask", "to": "a", "once": true}
	var bye: Dictionary = {"text_key": "bye", "to": "end"}
	var nodes: Array = [{"id": "a", "lines": [_line("hello")], "choices": [ask, bye]}]
	var def: DialogueDef = _add(&"dialogue.test.once", nodes)
	runner.begin(def)
	runner.choose(0)
	assert_eq(_answers(), ["bye"])
	runner.begin(def)
	assert_eq(_answers(), ["bye"], "also the next time")


func test_a_topic_leads_back_to_where_it_was_asked() -> void:
	var bye: Dictionary = {"text_key": "bye", "to": "end"}
	var hub: DialogueDef = _add(
		&"dialogue.test.hub",
		[{"id": "a", "lines": [_line("hello")], "topics": true, "choices": [bye]}]
	)
	_add(
		&"dialogue.test.topic",
		[
			{
				"id": "t",
				"lines": [_line("about it")],
				"effects": [{"do": "set_flag", "flag": "told"}],
				"next": [{"to": "end"}]
			}
		],
		{
			"mode": "topic",
			"topic_key": "ask about it",
			"when": [{"if": "flag", "flag": "told", "not": true}]
		}
	)
	runner.begin(hub)
	assert_eq(_answers(), ["ask about it", "bye"])
	runner.choose(0)
	assert_eq(_said(), "about it")
	runner.advance()
	assert_false(runner.is_over)
	assert_eq(_answers(), ["bye"], "the topic is no longer of use")
	runner.choose(0)
	assert_true(runner.is_over)


func test_the_most_important_usable_conversation_opens() -> void:
	var node: Dictionary = {"id": "a", "lines": [_line("x")], "next": [{"to": "end"}]}
	var npc: StringName = &"npc.test_opener"
	assert_null(DialogueDef.opener_of(npc))
	var usual: DialogueDef = _add(&"dialogue.test.usual", [node], {"npc": String(npc)})
	var urgent: DialogueDef = _add(
		&"dialogue.test.urgent", [node], {"npc": String(npc), "priority": 5.0, "when": _when("u")}
	)
	assert_eq(DialogueDef.opener_of(npc), usual)
	quests.set_flag(&"u")
	assert_eq(DialogueDef.opener_of(npc), urgent)


func test_a_circle_without_a_word_ends_with_an_error() -> void:
	var nodes: Array = [{"id": "a", "next": [{"to": "b"}]}, {"id": "b", "next": [{"to": "a"}]}]
	runner.begin(_add(&"dialogue.test.circle", nodes))
	assert_true(runner.is_over)
	assert_push_error("runs in circles")
