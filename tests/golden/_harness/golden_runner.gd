extends Node
## Renders each tests/golden/<feature>/<case>.json and compares it with <case>.png beside it.
## The case format is described in docs/contracts/checks.md.

const ROOT: String = "res://tests/golden"
const OUTPUT: String = "res://build/golden"
## A pixel counts as different when any channel moves by more than this (0 to 1).
const PIXEL_THRESHOLD: float = 0.06
const DEFAULT_TOLERANCE: float = 0.005

var _failures: int = 0
var _cases: int = 0
var _update: bool = false


func _ready() -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--feature="):
			only = arg.trim_prefix("--feature=")
		elif arg == "--update":
			_update = true
	for feature: String in DirAccess.get_directories_at(ROOT):
		if feature.begins_with("_") or (only != "" and feature != only):
			continue
		for file: String in DirAccess.get_files_at(ROOT.path_join(feature)):
			if file.get_extension() == "json":
				await _run_case(feature, file.get_basename())
	print("Golden: %d cases, %d failed" % [_cases, _failures])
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
	var baseline: Image = Image.load_from_file(baseline_path)
	baseline.convert(Image.FORMAT_RGB8)
	if baseline.get_size() != image.get_size():
		_fail(feature, case_name, "size is %s, not %s" % [image.get_size(), baseline.get_size()])
		return
	var tolerance: float = (parsed as Dictionary).get("tolerance", DEFAULT_TOLERANCE)
	var changed: float = _compare(baseline, image, output + ".diff.png")
	if changed > tolerance:
		var message: String = "%.2f%% of pixels changed, %.2f%% allowed. See %s"
		_fail(
			feature, case_name, message % [changed * 100.0, tolerance * 100.0, output + ".diff.png"]
		)
	else:
		print("PASS %s/%s (%.3f%% changed)" % [feature, case_name, changed * 100.0])


func _render(case: Dictionary) -> Image:
	var scene: PackedScene = load(case["scene"] as String) as PackedScene
	if scene == null:
		return null
	var size: Array = case.get("size", [960, 540])
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(size[0] as int, size[1] as int)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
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
	await get_tree().process_frame
	return image


## Returns the share of changed pixels and writes an image that marks them in red.
func _compare(baseline: Image, actual: Image, diff_path: String) -> float:
	var a: PackedByteArray = baseline.get_data()
	var b: PackedByteArray = actual.get_data()
	var limit: int = roundi(PIXEL_THRESHOLD * 255.0)
	var diff: PackedByteArray = PackedByteArray()
	diff.resize(a.size())
	var changed: int = 0
	for i: int in range(0, a.size(), 3):
		if (
			absi(a[i] - b[i]) > limit
			or absi(a[i + 1] - b[i + 1]) > limit
			or absi(a[i + 2] - b[i + 2]) > limit
		):
			changed += 1
			diff[i] = 255
		else:
			var grey: int = roundi((a[i] + a[i + 1] + a[i + 2]) / 9.0)
			diff[i] = grey
			diff[i + 1] = grey
			diff[i + 2] = grey
	if changed > 0:
		var size: Vector2i = actual.get_size()
		var image: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, diff)
		image.save_png(diff_path)
	return changed / (a.size() / 3.0)


func _fail(feature: String, case_name: String, reason: String) -> void:
	_failures += 1
	print("FAIL %s/%s: %s" % [feature, case_name, reason])
