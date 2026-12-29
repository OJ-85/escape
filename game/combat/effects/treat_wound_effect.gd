extends ItemEffect
## Ends a wound, such as a bandage on a bleeding arm. `params.wound` names it.

var _wound: StringName = &""


func extension_setup(params: Dictionary) -> void:
	_wound = StringName(params["wound"] as String)


func can_apply(user: Node, _amount: float) -> bool:
	var wounds: CombatWounds = CombatWounds.of(user)
	return wounds != null and wounds.has(_wound)


func apply(user: Node, _amount: float) -> void:
	CombatWounds.of(user).treat(_wound)
