extends Node
## Renders each tests/golden/<feature>/<case>.json and compares it with <case>.png beside it.
## The case format is described in docs/contracts/checks.md.

# This folder is hidden from the importer, so its classes have no global names.
const GoldenDiff = preload("res://tests/golden/_harness/golden_diff.gd")
const GoldenReport = preload("res://tests/golden/_harness/golden_report.gd")
## By path, because the check of this script alone knows no autoloads, which this one uses.
const LONGER_TEXTS: String = "res://tools/loc/loc_pseudo.gd"
const ROOT: String = "res://tests/golden"
const OUTPUT: String = "res://build/golden"
const DEFAULT_TOLERANCE: float = 0.005
const SELF_CHECK: String = ROOT + "/_harness/self_check/shaded.tscn"

var _failures: int = 0
var _cases: int = 0
var _update: bool = false
var _report: GoldenReport = GoldenReport.new()
## This run takes every `_parts`th case, counted from `_part`, which starts at 1.
var _part: int = 1
var _parts: int = 1


func _ready() -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--feature="):
			only = arg.trim_prefix("--feature=")
		elif arg == "--update":
			_update = true
		elif arg.begins_with("--part="):
			_part = arg.trim_prefix("--part=").to_int()
		elif arg.begins_with("--parts="):
			_parts = arg.trim_prefix("--parts=").to_int()
	var found: int = 0
	for feature: String in DirAccess.get_directories_at(ROOT):
		if feature.begins_with("_") or (only != "" and feature != only):
			continue
		for file: String in DirAccess.get_files_at(ROOT.path_join(feature)):
			if file.get_extension() != "json":
				continue
			if found % _parts == _part - 1:
				await _run_case(feature, file.get_basename())
			found += 1
	await _check_self()
	if not _update:
		var page: String = "index.html" if _parts == 1 else "index_part_%d.html" % _part
		_report.save(ProjectSettings.globalize_path(OUTPUT).path_join(page))
		if _failures > 0:
			print("Compare the images in build/golden/%s" % page)
	print("Golden: %d of %d cases, %d failed" % [_cases, found, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _run_case(feature: String, case_name: String) -> void:
	_cases += 1
	var base: String = ROOT.path_join(feature).path_join(case_name)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if not parsed is Dictionary:
		_fail(feature, case_name, "the case file is not a JSON object")
		return
	var image: Image = await _render(parsed as Dictionary)
	if image == null:
		_fail(feature, case_name, "its scene could not be loaded")
		return

	var baseline_path: String = ProjectSettings.globalize_path(base + ".png")
	if _update:
		image.save_png(baseline_path)
		print("UPDATED %s/%s" % [feature, case_name])
		return
	var output: String = ProjectSettings.globalize_path(OUTPUT.path_join(feature + "." + case_name))
	image.save_png(output + ".actual.png")
	if not FileAccess.file_exists(baseline_path):
		_fail(feature, case_name, "no baseline. Check the image, then run make golden-update")
		return
	# A copy, so that build/golden/ is complete when it is downloaded from a failed check.
	DirAccess.copy_absolute(baseline_path, output + ".baseline.png")
	var tolerance: float = (parsed as Dictionary).get("tolerance", DEFAULT_TOLERANCE)
	var diff: GoldenDiff = GoldenDiff.new(Image.load_from_file(baseline_path), image)
	if diff.image != null:
		diff.image.save_png(output + ".diff.png")
	var problem: String = diff.problem(tolerance)
	if problem != "":
		_fail(feature, case_name, problem)
	else:
		print("PASS %s/%s (%.3f%% changed)" % [feature, case_name, diff.changed * 100.0])
		_report.add("%s.%s" % [feature, case_name], "", diff.changed)


## A check that cannot fail is worth nothing: a broken shader must be noticed, every time.
func _check_self() -> void:
	var good: Image = await _render({"scene": SELF_CHECK})
	var again: Image = await _render({"scene": SELF_CHECK})
	var broken: Image = await _render({"scene": SELF_CHECK, "params": {"broken": true}})
	if GoldenDiff.new(good, again).problem(DEFAULT_TOLERANCE) != "":
		_fail("self_check", "same", "the same scene rendered twice differs")
	var diff: GoldenDiff = GoldenDiff.new(good, broken)
	if diff.problem(DEFAULT_TOLERANCE) == "":
		_fail("self_check", "broken", "a broken shader was not noticed")
	else:
		print("Self-check: a broken shader is noticed: %s" % diff.problem(DEFAULT_TOLERANCE))


func _render(case: Dictionary) -> Image:
	var scene: PackedScene = load(case["scene"] as String) as PackedScene
	if scene == null:
		return null
	var size: Array = case.get("size", [960, 540])
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(size[0] as int, size[1] as int)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# A case that opened a menu leaves the game paused, and the next one would stand still.
	get_tree().paused = false
	# Creatures made during play get a random name, and the name decides what they wear.
	seed(1)
	# A case that showed gamepad buttons would hand them on to the next one.
	# By name, because the check of this script alone knows no autoloads.
	get_node(^"/root/Services").call(&"other", &"ui").call(&"use_keyboard")
	add_child(viewport)
	# The clock stands in the corner of every scene with a display, so a change to it would
	# renew them all. Only the cases about the display show it.
	var settings: Node = get_node(^"/root/Settings")
	settings.call(&"set_value", &"setting.interface.clock", case.get("clock", false))
	# A case can ask for larger text: `"scale": 1.4`, on a screen laid out as a window is.
	if case.has("scale"):
		settings.call(&"set_value", &"setting.interface.scale", case["scale"])
		viewport.size_2d_override = Vector2i(
			roundi(viewport.size.x * 1080.0 / viewport.size.y), 1080
		)
		viewport.size_2d_override_stretch = true
	# `"longer": true` shows the case in a made-up language with longer words.
	if case.get("longer", false):
		(load(LONGER_TEXTS) as GDScript).call(&"start", case.get("longest", false) as bool)
	var node: Node = scene.instantiate()
	viewport.add_child(node)
	if node.has_method(&"golden_setup"):
		node.call(&"golden_setup", case.get("params", {}))
	for _frame: int in case.get("frames", 10) as int:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	viewport.queue_free()
	if case.get("longer", false):
		(load(LONGER_TEXTS) as GDScript).call(&"stop")
	if case.has("scale"):
		settings.call(&"reset_to_default", &"setting.interface.scale")
	await get_tree().process_frame
	return image


func _fail(feature: String, case_name: String, reason: String) -> void:
	_failures += 1
	print("FAIL %s/%s: %s" % [feature, case_name, reason])
	_report.add("%s.%s" % [feature, case_name], reason, 1.0)
