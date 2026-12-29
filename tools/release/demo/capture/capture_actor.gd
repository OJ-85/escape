class_name CaptureActor
extends BotScenario
## Plays the steps of a bot scenario in the world that is open, instead of in a sandbox.


func _init(steps: Array, tree: SceneTree) -> void:
	super({"sandbox": "", "steps": steps})
	_bot = Bot.new(tree)
	_bot.has_background_navigation = false
	_facts = BotFacts.new(tree)


## Returns "" when every step worked.
func act() -> String:
	if not mistakes.is_empty():
		return "; ".join(mistakes)
	_facts.listen()
	var problem: String = await _play_steps()
	_facts.stop_listening()
	Bot.let_go()
	return problem
