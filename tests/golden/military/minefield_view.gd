extends Node
## The minefield at night, with the player close enough to see some of the marks.


func golden_setup(_params: Dictionary) -> void:
	var sandbox: Sandbox = Bot.load_sandbox("buffer/minefield")
	sandbox.add_to_group(&"senses_presented")
	sandbox.start_hour = 23.5
	sandbox.player_position = Vector2(100, 20)
	add_child(sandbox)
	for marks: Node in find_children("*", "MilitaryMineMarks", true, false):
		marks.set_process(false)
