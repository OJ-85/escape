extends ItemEffect
## Something that works for a while, such as an injection. `params.buff` names an entry of
## `buffs` in content/tuning/arsenal.json, and the amount is how many seconds it lasts.

var _buff: StringName = &""


func extension_setup(params: Dictionary) -> void:
	_buff = StringName(params["buff"] as String)


## A second dose is refused until most of the first is over, because it would be wasted.
func can_apply(user: Node, amount: float) -> bool:
	var effects: ArsenalEffects = ArsenalEffects.of(user)
	return effects != null and effects.seconds_left(_buff) < amount / 2.0


func apply(user: Node, amount: float) -> void:
	ArsenalEffects.of(user).start(_buff, amount)
