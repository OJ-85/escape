extends RefCounted
## Console commands for the disguise.


func _init() -> void:
	Debug.register(&"disguise", "disguise [on|off|blow]", "Wear the uniform", _disguise)
	Debug.register(&"paper", "paper", "Start the last step of the Paper route", _paper)


func _paper(_args: PackedStringArray) -> String:
	var escape: EscapeSystem = EscapeSystem.current(Engine.get_main_loop() as SceneTree)
	if escape == null:
		return "There is no world"
	escape.reveal(&"route.paper")
	escape.choose(&"route.paper")
	escape.fill_bag(&"route.paper")
	return "On the way" if escape.begin(&"route.paper") else "The route is not ready"


func _disguise(args: PackedStringArray) -> String:
	var disguise: PaperDisguise = PaperDisguise.current(Engine.get_main_loop() as SceneTree)
	var inventory: InventoryComponent = StoryRule.inventory()
	if disguise == null or inventory == null:
		return "There is no player"
	match "" if args.is_empty() else args[0]:
		"on":
			PaperDisguise.dress(inventory)
		"off":
			PaperDisguise.undress(inventory)
		"blow":
			disguise.blow()
	var state: String = "blown" if disguise.is_blown() else "worn" if disguise.is_worn() else "off"
	return "%s, suspicion %.2f %s" % [state, disguise.suspicion, disguise.fault]
