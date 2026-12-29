extends Label
## Overlay `director`: the budget of the night and what it was spent on, live.


func _process(_delta: float) -> void:
	text = Debug.execute("director")
