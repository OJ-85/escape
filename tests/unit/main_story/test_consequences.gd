extends GutTest
## What the player decides is heard of again: somebody speaks of it or does something about it
## later, and the epilogue of every way out has a page for it.

## The decision, and the flag that its consequence hangs on if that is another one.
const DECISIONS: Dictionary[String, String] = {
	"main.told_terminal": "",
	"main.kept_quiet": "main.terminal_found_out",
	"main.false_reading": "main.solvay_taken",
	"main.solvay_hidden": "",
	"main.reyes_ally": "",
	"main.reyes_looks_away": "",
	"main.wren_unforgiven": "",
	"main.owes_brandt": "",
	"buffer.list_read": "buffer.list_aired",
	"buffer.list_filed": "",
	"strand.refused": "",
	"strand.sayre_confessed": "",
	"strand.sayre_turned": "",
	"strand.sayre_exposed": "",
	"side.dead_letters.relay": "",
}
const PEOPLE: Array[String] = ["teo", "thole", "dahl", "rusk", "imani", "kit"]


func _rules_of(node: Variant, flags: Dictionary[String, bool]) -> void:
	if node is Dictionary:
		var rule: Dictionary = node
		if rule.get("if", "") == "flag":
			flags[rule["flag"] as String] = true
		for value: Variant in rule.values():
			_rules_of(value, flags)
	elif node is Array:
		for value: Variant in node as Array:
			_rules_of(value, flags)


func _asked_in_talks() -> Dictionary[String, bool]:
	var flags: Dictionary[String, bool] = {}
	for each: ContentDef in Content.registry(DialogueDef.KIND).all():
		_rules_of((each as DialogueDef).nodes, flags)
		_rules_of((each as DialogueDef).when, flags)
	for each: ContentDef in Content.registry(&"quests").all():
		_rules_of((each as QuestDef).requires, flags)
	return flags


func _asked_in_epilogues() -> Dictionary[String, bool]:
	var flags: Dictionary[String, bool] = {}
	for def: EndingDef in EndingDef.epilogues():
		_rules_of(def.slides, flags)
	return flags


func test_every_decision_is_heard_of_again() -> void:
	var talks: Dictionary[String, bool] = _asked_in_talks()
	var pages: Dictionary[String, bool] = _asked_in_epilogues()
	for decision: String in DECISIONS:
		var later: String = DECISIONS[decision]
		assert_true(talks.has(decision), decision + " matters before the end")
		assert_true(pages.has(decision) or pages.has(later), decision + " has a page")


func test_companions_speak_of_what_happens() -> void:
	for person: String in PEOPLE:
		for about: String in ["date", "wren", "other", "route"]:
			var id: StringName = StringName("dialogue.companions.%s_%s" % [person, about])
			var talk: DialogueDef = Content.registry(DialogueDef.KIND).get_def(id) as DialogueDef
			assert_eq(talk.npc, StringName("npc.companions." + person))


func test_taking_the_seat_is_no_escape() -> void:
	var seat: EndingDef = EndingDef.find(&"seat")
	assert_false(seat.escaped)
	assert_true(seat.is_way_out(), "but it is remembered")
