class_name SkillBody
extends Node
## Carries out what perks and the difficulty do to the player. In the `player` slot, after
## everything it changes.

var _system: ProgressionSystem = null

@onready var _player: PlayerController = Components.entity_of(self) as PlayerController


func _ready() -> void:
	_system = ProgressionSystem.current(get_tree())
	if _system == null or _player == null:
		return
	_player.modifiers.stamina_cost.append(_system.effect.bind(&"stamina_cost"))
	_player.modifiers.stamina_regen.append(_system.effect.bind(&"stamina_regen"))
	HealthComponent.of(self).modifiers.append(_take_hit)
	# WeaponHands and ViralBody set the scale at the same signal, and were added earlier.
	MeleeAttacker.of(self).move_started.connect(_on_move_started)
	Events.combat.entity_died.connect(_on_died)
	Events.items.used.connect(_on_used)
	_system.perks_changed.connect(_apply)
	_apply()


## What has to be set once, when a perk is taken or a save loaded.
func _apply() -> void:
	TraversalComponent.of(self).has_long_jump = _system.effect(&"long_jump") > 0.0
	var backpack: ItemGrid = InventoryComponent.of(self).backpack
	var tuning: TuningTable = Content.tuning(&"items")
	var rows: int = tuning.integer("backpack.rows") + roundi(_system.effect(&"backpack_rows"))
	# Never smaller, because something may lie in the last row.
	if backpack.size() < backpack.columns * rows:
		backpack.resize(backpack.columns, rows)


func _take_hit(info: DamageInfo) -> void:
	info.amount *= _system.effect(&"damage_taken") * RunMode.current().damage_taken()


func _on_move_started(_move: StringName) -> void:
	MeleeAttacker.of(self).moveset.damage_scale *= _system.effect(&"melee_damage")


func _on_died(entity: Node, info: DamageInfo) -> void:
	if SkillSources.is_foe(entity) and SkillSources.is_by_player(info):
		var stamina: MeterComponent = MeterComponent.of(self, MeterComponent.STAMINA)
		stamina.value += _system.effect(&"kill_stamina")


func _on_used(entity: Node, stack: ItemStack) -> void:
	if entity != _player:
		return
	var healed: float = 0.0
	for use_effect: Dictionary in ItemDef.of(stack).use_effects:
		if use_effect["effect"] == "heal":
			healed += use_effect["amount"] as float
	HealthComponent.of(self).heal(healed * _system.effect(&"healing"))
