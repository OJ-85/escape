extends StoryRule
## The condition `can_trade` and the effect `trade`, which opens the trading screen once the
## conversation is over.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var desk: TradeDesk = TradeDesk.current(tree())
	return desk != null and desk.refusal(id_in(args, "trader"), player()) == &""


func apply(_rule: StringName, args: Dictionary) -> void:
	var stage: TradeStage = TradeStage.current(tree())
	if stage != null:
		stage.open(id_in(args, "trader"))
