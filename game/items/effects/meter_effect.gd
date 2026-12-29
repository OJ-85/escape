extends ItemEffect
## Raises or lowers a meter, such as stamina or Viral Load. `params.meter` names it.

var _meter: StringName = &""


func extension_setup(params: Dictionary) -> void:
	_meter = StringName(params["meter"] as String)


func can_apply(user: Node, amount: float) -> bool:
	var meter: MeterComponent = MeterComponent.of(user, _meter)
	if meter == null:
		return false
	return not is_equal_approx(clampf(meter.value + amount, 0.0, meter.maximum), meter.value)


func apply(user: Node, amount: float) -> void:
	MeterComponent.of(user, _meter).value += amount
