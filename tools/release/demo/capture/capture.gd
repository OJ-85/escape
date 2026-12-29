extends Node
## Films one shot. Use it through tools/release/demo/capture/film.sh.
##
## The engine writes a film from its first frame on, so this prints where the shot begins and
## the script cuts there.

## Lights and effects need a few frames until they are all there.
const DRAWN_FRAMES: int = 6

var _still_path: String = ""


func _ready() -> void:
	# Drawing without a graphics card is slow, so frames that nobody sees are not drawn. Game
	# time goes on because of --fixed-fps. Drop this if the game gets GPU particles.
	RenderingServer.render_loop_enabled = false
	var path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			path = argument.trim_prefix("--shot=")
		elif argument.begins_with("--still="):
			_still_path = argument.trim_prefix("--still=")
	# The flow frees the current scene, which must not be this one.
	get_tree().current_scene = null
	var shot: CaptureShot = CaptureShot.from_file(path, get_tree())
	await shot.prepare()
	await _wait(shot.data.get("warm_up", 12.0) as float)
	shot.bring_enemies()
	if _still_path == "":
		RenderingServer.render_loop_enabled = true
	print("SHOT BEGINS %d" % Engine.get_process_frames())
	shot.act()
	shot.add_camera()
	if _still_path != "":
		await _wait(shot.data.get("still", shot.seconds() / 2.0) as float)
		RenderingServer.render_loop_enabled = true
		for _frame: int in DRAWN_FRAMES:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_still_path)
	else:
		await _wait(shot.seconds())
	print("SHOT ENDS %d" % Engine.get_process_frames())
	Bot.let_go()
	get_tree().quit()


func _wait(seconds: float) -> void:
	var frames: int = roundi(seconds * Engine.physics_ticks_per_second)
	for _frame: int in frames:
		await get_tree().physics_frame
