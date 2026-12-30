class_name DeathPrice
extends RefCounted
## What a death costs besides the backpack: worn weapons, and for a home that nobody held until
## morning also supplies, a trap or lamp, and some Viral Load. The numbers are in the group
## `death` of the tuning, so that a difficulty mode can change them.

const STREAM: StringName = &"death"


## The hideout that the dead player leaves to the attackers, or null. The yard and the roof
## count, or dying on the doorstep would be the cheap way out.
static func lost_home(player: Node2D) -> HideoutState:
	var tree: SceneTree = player.get_tree()
	var homes: HideoutSystem = HideoutSystem.current(tree)
	var director: NightDirector = NightDirector.current(tree)
	var is_attacked: bool = director != null and director.is_attacking()
	if homes == null or not (GameClock.is_night() or is_attacked) or _number("home.most") <= 0.0:
		return null
	var margin: float = Content.tuning(&"hideout").number("home_margin_m")
	return homes.home_at(player.global_position, Layers.Level.STREET, margin)


## Call while the home around the dead player is still loaded.
static func pay(player: Node2D) -> void:
	_wear_weapons(InventoryComponent.of(player))
	var home: HideoutState = lost_home(player)
	if home == null:
		return
	var random: RandomNumberGenerator = Rng.stream(STREAM)
	var tree: SceneTree = player.get_tree()
	var share: float = random.randf_range(_number("home.least"), _number("home.most"))
	var lost: int = 0
	for node: Node in tree.get_nodes_in_group(HideoutStash.GROUP):
		var stash: HideoutStash = node as HideoutStash
		if stash.hideout_id == home.id:
			lost += stash.lose_supplies(share, random)
	if lost > 0:
		Events.ui.toast_requested.emit(&"progression.death.stash_lost", {"count": lost})
	if _wreck_one(tree, home.id, random):
		Events.ui.toast_requested.emit(&"progression.death.fitting_lost", {})
	_infect(ViralLoad.of(player))


static func _wear_weapons(inventory: InventoryComponent) -> void:
	var share: float = _number("weapon_wear")
	# A blade that was dropped in the mud is worse for it, but several deaths in a row must not
	# leave the player with nothing to fight with.
	var floor_at: float = _number("weapon_floor")
	if inventory == null or share <= 0.0:
		return
	for index: int in inventory.hotbar.size():
		var weapon: WeaponStack = WeaponStack.of(inventory.hotbar.at(index))
		if weapon != null and weapon.condition() > floor_at:
			var left: float = maxf(weapon.condition() - share, floor_at)
			weapon.stack.state[WeaponStack.DURABILITY] = weapon.def.durability * left
	inventory.hotbar.changed.emit()


static func _wreck_one(tree: SceneTree, home: StringName, random: RandomNumberGenerator) -> bool:
	var whole: Array[HideoutFitting] = []
	for node: Node in tree.get_nodes_in_group(HideoutFitting.GROUP):
		var fitting: HideoutFitting = node as HideoutFitting
		if fitting.hideout_id == home and fitting.can_be_wrecked():
			whole.append(fitting)
	if whole.is_empty():
		return false
	whole[random.randi() % whole.size()].wreck()
	return true


## Never as far as the state in which traders and daylight turn against the player, or a few
## bad nights in a row could not be recovered from.
static func _infect(viral: ViralLoad) -> void:
	if viral == null:
		return
	var limit: float = ViralLoad.tuning().number("states.turning.from") - 1.0
	var points: float = minf(_number("home.viral_load"), limit - viral.amount())
	if points > 0.0:
		viral.add(points)


static func _number(key: String) -> float:
	return ProgressionSystem.tuning().number("death." + key)
