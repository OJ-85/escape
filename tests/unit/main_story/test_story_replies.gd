extends GutTest
## Answers that say different things get different replies, in the talks that carry the plot.
## Also: what the player reads out at the end of the Signal route is something they have.

const TALKS: Dictionary[StringName, Array] = {
	&"dialogue.main.wren_count": ["b"],
	&"dialogue.signal.plan_night": ["a", "night", "trust"],
	&"dialogue.signal.dawn": ["a"],
}


func _node(id: StringName, node_id: String) -> Dictionary:
	var def: DialogueDef = Content.registry(DialogueDef.KIND).get_def(id) as DialogueDef
	for node: Dictionary in def.nodes:
		if node["id"] == node_id:
			return node
	return {}


func test_every_answer_has_its_own_reply() -> void:
	for id: StringName in TALKS:
		for node_id: String in TALKS[id]:
			var replies: Dictionary[String, bool] = {}
			var choices: Array = _node(id, node_id)["choices"]
			for choice: Dictionary in choices:
				replies[choice["to"] as String] = true
			assert_eq(replies.size(), choices.size(), "%s, %s" % [id, node_id])


func test_nobody_reads_names_that_osei_has_not_given() -> void:
	var osei: Dictionary = {"if": "flag", "flag": "signal.osei"}
	var without: Dictionary = {"if": "flag", "flag": "signal.osei", "not": true}
	var rules: Dictionary[String, Array] = {}
	for choice: Dictionary in _node(&"dialogue.signal.dawn", "a")["choices"]:
		rules[choice["to"] as String] = choice.get("when", []) as Array
	assert_eq(rules["names"], [osei])
	assert_eq(rules["count"], [without])


func test_the_letter_for_the_operator_is_given_to_wren() -> void:
	var talk: DialogueDef = (
		Content.registry(DialogueDef.KIND).get_def(&"dialogue.side.dead_letters_wren")
		as DialogueDef
	)
	assert_eq(talk.npc, &"npc.main.wren")
	assert_false(Content.registry(&"side_spots").has(&"side_spot.dead_letters_to_relay"))
