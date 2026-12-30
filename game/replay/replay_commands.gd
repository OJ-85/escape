extends RefCounted
## Console commands of the replay feature.


func _init() -> void:
	Debug.register(&"runcode", "runcode", "Show the code of this run", _code)
	Debug.register(
		&"runprint", "runprint [seed]", "Compare regions and loot between two computers", _print
	)
	Debug.register(&"plus", "plus [step]", "Show or change the step of New Game Plus", _plus)


func _code(_words: PackedStringArray) -> String:
	return ReplayService.current().snapshot().code()


func _print(words: PackedStringArray) -> String:
	var run_seed: int = Rng.run_seed
	if not words.is_empty():
		run_seed = ReplayCode.read(" ".join(words)).run_seed
	return "\n".join(ReplayPrint.lines(run_seed))


func _plus(words: PackedStringArray) -> String:
	if not words.is_empty():
		ReplayService.current().set_plus(words[0].to_int())
	return "New Game Plus %d" % ReplayService.current().plus
