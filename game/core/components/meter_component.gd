class_name MeterComponent
extends Node
## A named amount that is spent and refilled, such as stamina or Viral Load.
## An entity can have several, told apart by `id`.

signal changed(value: float, maximum: float)

const STAMINA: StringName = &"stamina"
const VIRAL_LOAD: StringName = &"viral_load"

@export var id: StringName = STAMINA
@export var maximum: float = 100.0
@export var value: float = 100.0:
	set = _set_value


static func of(node: Node, meter_id: StringName) -> MeterComponent:
	return Components.find(node, _key(meter_id)) as MeterComponent


static func _key(meter_id: StringName) -> StringName:
	return StringName("meter:" + meter_id)


func _enter_tree() -> void:
	Components.register(self, _key(id))


func _exit_tree() -> void:
	Components.unregister(self, _key(id))


## Spends the whole amount or nothing.
func try_spend(amount: float) -> bool:
	if value < amount:
		return false
	value -= amount
	return true


func save_state() -> Dictionary:
	return {"value": value, "maximum": maximum}


func load_state(state: Dictionary) -> void:
	maximum = state["maximum"] as float
	value = state["value"] as float


func _set_value(new_value: float) -> void:
	var limited: float = clampf(new_value, 0.0, maximum)
	if is_equal_approx(limited, value):
		return
	value = limited
	changed.emit(value, maximum)
