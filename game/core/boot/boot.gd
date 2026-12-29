extends Node
## The first scene. Started with `-- --smoke-test` it proves the build runs, then quits.


func _ready() -> void:
	if "--smoke-test" in OS.get_cmdline_user_args():
		_run_smoke_test()


func _run_smoke_test() -> void:
	for _frame: int in 30:
		await get_tree().process_frame
	print("SMOKE TEST OK")
	get_tree().quit()
