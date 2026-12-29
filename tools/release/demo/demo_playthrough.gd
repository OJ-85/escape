extends "res://tools/playthrough/playthrough.gd"
## The playthrough of the demo. Use it through tools/release/demo/bot.sh.


func _create_story(survivor: PlaythroughBot, log_book: PlaythroughLog) -> PlaythroughAct1:
	return DemoPlaythroughAct.new(survivor, log_book)
