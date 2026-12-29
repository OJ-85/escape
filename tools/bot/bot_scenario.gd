class_name BotScenario
extends RefCounted
## Reads a scenario file and plays it with a Bot. The format is in docs/features/bot.md.

const SETTINGS: Array[String] = [
	"about", "sandbox", "seed", "hour", "clock_running", "commands", "steps"
]
const PLACE: Array[String] = ["at_m", "target"]
## What each step must have, and may have. One of the names in a nested list is enough.
const STEPS: Dictionary[String, Dictionary] = {
	"walk_to": {"needs": [PLACE], "may": ["reach_m", "within"]},
	"go_to": {"needs": [PLACE], "may": ["reach_m", "within"]},
	"use": {"needs": ["target"], "may": ["within"]},
	"fight": {"needs": ["target"], "may": ["within", "skill"]},
	"aim_at": {"needs": [PLACE], "may": []},
	"stop_aiming": {"needs": [], "may": []},
	"press": {"needs": ["action"], "may": []},
	"hold": {"needs": ["action", "seconds"], "may": []},
	"release": {"needs": ["action"], "may": []},
	"wait": {"needs": ["seconds"], "may": []},
	"wait_until": {"needs": ["expect", "within"], "may": []},
	"expect": {"needs": ["expect"], "may": []},
	"command": {"needs": ["line"], "may": []},
	"measure": {"needs": ["frames"], "may": ["median_ms"]},
}

var data: Dictionary = {}
## Mistakes in the file. A scenario with mistakes cannot be played.
var mistakes: PackedStringArray = []
## One line for each step played.
var report: PackedStringArray = []
var sandbox: Sandbox = null

var _bot: Bot = null
var _facts: BotFacts = null


static func from_file(path: String) -> BotScenario:
	var json: JSON = JSON.new()
	var is_read: bool = json.parse(FileAccess.get_file_as_string(path)) == OK
	if is_read and json.data is Dictionary:
		return BotScenario.new(json.data as Dictionary)
	var broken: BotScenario = BotScenario.new({"sandbox": "core", "steps": []})
	broken.mistakes = ["not a JSON object, line %d: %s" % [json.get_error_line(), path]]
	return broken


func _init(scenario: Dictionary) -> void:
	data = scenario
	_check()


## Plays every step. Returns "" on success, otherwise the first thing that went wrong.
## The sandbox stays below `host`, so the caller can look at it before freeing it.
func play(host: Node) -> String:
	if not mistakes.is_empty():
		return "; ".join(mistakes)
	sandbox = Bot.load_sandbox(data["sandbox"] as String)
	if sandbox == null:
		return "no such sandbox: %s" % data["sandbox"]
	sandbox.run_seed = int(data.get("seed", sandbox.run_seed) as float)
	sandbox.start_hour = data.get("hour", sandbox.start_hour)
	sandbox.clock_running = data.get("clock_running", sandbox.clock_running)
	_bot = Bot.new(host.get_tree())
	_facts = BotFacts.new(host.get_tree())
	_facts.listen()
	host.add_child(sandbox)
	await _bot.frames(3)
	for line: String in data.get("commands", []):
		report.append("> %s: %s" % [line, Debug.execute(line)])
	var problem: String = await _play_steps()
	_facts.stop_listening()
	Bot.let_go()
	return problem


func _play_steps() -> String:
	var number: int = 0
	for step: Dictionary in data["steps"]:
		number += 1
		var start: int = Engine.get_physics_frames()
		var problem: String = await _play_step(step)
		var frames: int = Engine.get_physics_frames() - start
		var name: String = "%d %s" % [number, _describe(step)]
		if problem != "":
			report.append("FAIL %s: %s" % [name, problem])
			return "step %s: %s" % [name, problem]
		report.append("ok %s (%.1f s)" % [name, float(frames) / Engine.physics_ticks_per_second])
	return ""


func _play_step(step: Dictionary) -> String:
	var within: float = step.get("within", 30.0)
	match step["do"]:
		"walk_to", "go_to":
			return await _play_move(step, within)
		"use", "fight":
			return await _play_encounter(step, within)
		"aim_at":
			var at: Vector2 = _place(step)
			if not at.is_finite():
				return "there is no %s" % step.get("target")
			_bot.aim_at(at)
			await _bot.frames(1)
		"stop_aiming":
			_bot.stop_aiming()
		"press":
			await _bot.press(StringName(step["action"] as String))
		"hold":
			# Zero seconds means: keep it pressed until a `release`.
			if step["seconds"] as float > 0.0:
				await _bot.hold(StringName(step["action"] as String), step["seconds"] as float)
			else:
				Input.action_press(StringName(step["action"] as String))
		"release":
			Input.action_release(StringName(step["action"] as String))
		"wait":
			await _bot.seconds(step["seconds"] as float)
		"wait_until":
			var question: String = step["expect"]
			var is_true: Callable = func() -> bool: return _facts.ask(question) == ""
			if not await _bot.wait_until(is_true, within):
				return "not within %s s: %s" % [within, _facts.ask(question)]
		"expect":
			return _facts.ask(step["expect"] as String)
		"command":
			report.append("> %s: %s" % [step["line"], Debug.execute(step["line"] as String)])
			await _bot.frames(1)
		"measure":
			return await _play_measure(step)
	return ""


func _play_move(step: Dictionary, within: float) -> String:
	var at: Vector2 = _place(step)
	if not at.is_finite():
		return "there is no %s" % step.get("target")
	var arrived: bool = false
	if step["do"] == "walk_to":
		arrived = await _bot.walk_to(at, Units.m(step.get("reach_m", 0.2) as float), within)
	elif step.has("target"):
		var reach: float = Units.m(step.get("reach_m", 1.5) as float)
		arrived = await _bot.go_to_node(_facts.node(step["target"] as String), reach, within)
	else:
		arrived = await _bot.go_to(at, Units.m(step.get("reach_m", 0.25) as float), within)
	if arrived:
		return ""
	return "did not arrive, stopped at %s m" % (_bot.player.global_position / Units.PER_METRE)


func _play_encounter(step: Dictionary, within: float) -> String:
	var target: Node2D = _facts.node(step["target"] as String)
	if target == null:
		return "there is no %s" % step["target"]
	if step["do"] == "use":
		return "" if await _bot.use(target, within) else "could not use it"
	if await _bot.fight(target, within, step.get("skill", 1.0) as float):
		return ""
	return "lost or ran out of time, with %.0f health left" % _facts.health("Player")


func _play_measure(step: Dictionary) -> String:
	var probe: PerformanceProbe = PerformanceProbe.new()
	await probe.measure(_bot.tree, int(step["frames"] as float))
	report.append("> %s" % probe.summary())
	if probe.median_ms() > (step.get("median_ms", INF) as float):
		return "median frame %.2f ms, %s allowed" % [probe.median_ms(), step["median_ms"]]
	return ""


func _place(step: Dictionary) -> Vector2:
	if step.has("at_m"):
		var at: Array = step["at_m"]
		return Vector2(at[0] as float, at[1] as float) * Units.PER_METRE
	var target: Node2D = _facts.node(step["target"] as String)
	return target.global_position if target != null else Bot.NOWHERE


func _describe(step: Dictionary) -> String:
	for key: String in ["target", "at_m", "action", "expect", "seconds", "line"]:
		if step.has(key):
			return "%s %s" % [step["do"], step[key]]
	return step["do"]


func _check() -> void:
	for key: String in data:
		if key not in SETTINGS:
			mistakes.append("unknown setting '%s'" % key)
	if not data.get("sandbox") is String:
		mistakes.append("'sandbox' is missing")
	if not data.get("steps") is Array:
		mistakes.append("'steps' is missing")
		return
	var number: int = 0
	for step: Variant in data["steps"] as Array:
		number += 1
		if not step is Dictionary or not STEPS.has((step as Dictionary).get("do")):
			mistakes.append("step %d: 'do' must be one of %s" % [number, ", ".join(STEPS.keys())])
			continue
		for mistake: String in _check_step(step as Dictionary):
			mistakes.append("step %d (%s): %s" % [number, (step as Dictionary)["do"], mistake])


func _check_step(step: Dictionary) -> PackedStringArray:
	var result: PackedStringArray = []
	var rules: Dictionary = STEPS[step["do"]]
	var known: Array = ["do"] + (rules["may"] as Array)
	for need: Variant in rules["needs"]:
		var choices: Array = need if need is Array else [need]
		known.append_array(choices)
		if not choices.any(func(key: String) -> bool: return step.has(key)):
			result.append("needs %s" % " or ".join(choices))
	for key: String in step:
		if key not in known:
			result.append("does not take '%s'" % key)
	if step.has("action") and not InputMap.has_action(StringName(str(step["action"]))):
		result.append("no such action: %s" % step["action"])
	return result
