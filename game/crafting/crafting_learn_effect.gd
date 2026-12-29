extends ItemEffect
## Reading a blueprint teaches its recipes. `params.blueprint` is the item.

var _blueprint: StringName = &""


func extension_setup(params: Dictionary) -> void:
	_blueprint = StringName(params["blueprint"] as String)


## One that was read already is kept, for barter.
func can_apply(user: Node, _amount: float) -> bool:
	var system: CraftingSystem = CraftingSystem.current(user.get_tree())
	return system != null and not system.has_read(_blueprint)


func apply(user: Node, _amount: float) -> void:
	CraftingSystem.current(user.get_tree()).learn(_blueprint)
	var def: ItemDef = Content.items.get_def(_blueprint) as ItemDef
	Events.ui.toast_requested.emit(&"crafting.learned", {"item": Localization.text(def.name_key)})
