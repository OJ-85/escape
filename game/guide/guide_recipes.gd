class_name GuideRecipes
extends RefCounted
## What the player knows how to make out of an item, and how to make the item. Recipes that
## have to be learned first stay a secret.


## The names of everything that takes the item, in the order of the alphabet.
static func uses_of(tree: SceneTree, item_id: StringName) -> PackedStringArray:
	var names: PackedStringArray = []
	for recipe: RecipeDef in _known(tree):
		if recipe.costs().has(item_id):
			var name: String = Localization.text(recipe.item_def().name_key)
			if not name in names:
				names.append(name)
	names.sort()
	return names


## The materials with their numbers, such as "2 Cloth".
static func materials_of(tree: SceneTree, item_id: StringName) -> PackedStringArray:
	var names: PackedStringArray = []
	for recipe: RecipeDef in _known(tree):
		if recipe.item != item_id:
			continue
		var costs: Dictionary[StringName, int] = recipe.costs()
		for id: StringName in costs:
			var name: String = Localization.text((Content.items.get_def(id) as ItemDef).name_key)
			names.append(Localization.text(&"guide.amount", {"item": name, "count": costs[id]}))
		break
	return names


static func _known(tree: SceneTree) -> Array[RecipeDef]:
	var result: Array[RecipeDef] = []
	var crafting: CraftingSystem = CraftingSystem.current(tree)
	if crafting == null:
		return result
	for def: ContentDef in Content.registry(RecipeDef.KIND).all():
		if crafting.knows(def as RecipeDef):
			result.append(def as RecipeDef)
	return result
