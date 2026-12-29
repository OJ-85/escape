extends Label
## Overlay `senses`: the numbers behind sight and light, live.


func _process(_delta: float) -> void:
	text = Debug.execute("senses")
