extends Node
## The first scene of the game. Hands over to the flow service, which replaces it.


func _ready() -> void:
	# The boot scene makes this the current scene at the end of the frame.
	await get_tree().process_frame
	(Services.other(&"flow") as FlowService).start(OS.get_cmdline_user_args())
