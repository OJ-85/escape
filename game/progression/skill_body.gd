class_name SkillBody
extends Node
## Carries out what perks, gear and the difficulty do to the player. In the `player` slot,
## after everything it changes. SkillBlows does the part that concerns the player's own blows.

const KEY: StringName = &"skill_body"
const VISIBILITY: StringName = &"progression.skills"
## Effects that work like the infection does, so ViralLoad adds them to its own.
const LIKE_INFECTION: Array[StringName] = [&"sense_m", &"night_vision", &"viral_gain", &"light_air"]

## Return more effects as a dictionary, by the names of perks. Call `refresh` after a change.
var extra_sources: Array[Callable] = []

## Null in worlds where nobody learns, such as the sandboxes of other features.
var _system: ProgressionSystem = null
var _noise: float = 1.0
var _hurt_left: float = 0.0
var _like_infection: Dictionary = {}

@onready var _player: PlayerController = Components.entity_of(self) as PlayerController
@onready var _health: HealthComponent = HealthComponent.of(self)


static func of(node: Node) -> SkillBody:
	return Components.find(node, KEY) as SkillBody


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	_system = ProgressionSystem.current(get_tree())
	if _player == null:
		set_physics_process(false)
		return
	_player.modifiers.stamina_cost.append(effect.bind(&"stamina_cost"))
	_player.modifiers.stamina_regen.append(effect.bind(&"stamina_regen"))
	CombatBody.add_speed_modifier(_player, _speed)
	_health.modifiers.append(_take_hit)
	_health.damaged.connect(_on_damaged)
	ViralLoad.of(self).extra_sources.append(func() -> Dictionary: return _like_infection)
	add_child(SkillBlows.new(self))
	Events.combat.entity_died.connect(_on_died)
	Events.items.used.connect(_on_used)
	NightDirector.events().night_planned.connect(_on_night_planned)
	if _system != null:
		_system.perks_changed.connect(refresh)
	refresh()


func _physics_process(delta: float) -> void:
	_hurt_left -= delta
	# The senses are those of the current world, which changes when the player travels.
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses != null:
		var seen: float = effect(&"visibility")
		var crouch: StealthCrouch = StealthCrouch.of(self)
		if crouch != null and crouch.is_sneaking:
			seen *= effect(&"crouch_visibility")
		senses.set_visibility_modifier(VISIBILITY, seen)


## The strength of an effect from all perks and gear together. See PerkDef.FACTORS.
func effect(id: StringName) -> float:
	var sources: Array[Dictionary] = []
	for extra: Callable in extra_sources:
		sources.append(extra.call() as Dictionary)
	var added: float = PerkDef.combined(sources, id)
	if _system == null:
		return added
	var learned: float = _system.effect(id)
	return learned * added if id in PerkDef.FACTORS else learned + added


## What has to be set once, when a perk is taken, gear changes or a save is loaded.
func refresh() -> void:
	TraversalComponent.of(self).has_long_jump = effect(&"long_jump") > 0.0
	_resize_backpack()
	_set_stamina()
	_set_poise()
	CombatWounds.of(self).chance_scale = effect(&"wound_chance")
	WeaponShooter.of(self).damage_scale = effect(&"gun_damage")
	var guard: Dictionary[String, float] = MeleeAttacker.of(self).guard_factors
	guard["arc_degrees"] = effect(&"guard_arc")
	guard["break_stagger_seconds"] = effect(&"guard_break")
	# Crouching scales the same number, so only the difference is written.
	var noise: float = effect(&"noise")
	NoiseEmitter.of(self).radius_scale *= noise / _noise
	_noise = noise
	for id: StringName in LIKE_INFECTION:
		_like_infection[String(id)] = effect(id)


func _resize_backpack() -> void:
	var backpack: ItemGrid = InventoryComponent.of(self).backpack
	var tuning: TuningTable = Content.tuning(&"items")
	var rows: int = tuning.integer("backpack.rows") + roundi(effect(&"backpack_rows"))
	# Never smaller, because something may lie in the last row.
	if backpack.size() < backpack.columns * rows:
		backpack.resize(backpack.columns, rows)


func _set_stamina() -> void:
	var stamina: MeterComponent = MeterComponent.of(self, MeterComponent.STAMINA)
	var most: float = Content.tuning(&"player").number("stamina.maximum") + effect(&"stamina_max")
	var gained: float = most - stamina.maximum
	stamina.maximum = most
	stamina.value += gained if gained > 0.0 else 0.0


func _set_poise() -> void:
	var body: CombatBody = CombatBody.of(self)
	body.overrides.erase("poise")
	var factor: float = effect(&"poise")
	if not is_equal_approx(factor, 1.0):
		var usual: float = CombatDamage.tuning().number("bodies.%s.poise" % body.profile)
		body.overrides["poise"] = usual * factor


func _speed() -> float:
	var fright: float = effect(&"hurt_speed") if _hurt_left > 0.0 else 0.0
	return effect(&"speed") * (1.0 + fright)


func _take_hit(info: DamageInfo) -> void:
	info.amount *= effect(&"damage_taken") * RunMode.current().damage_taken()
	if info.amount >= _health.health and _can_cheat_death(info):
		_system.cheated_on_day = GameClock.day()
		info.amount = maxf(_health.health - 1.0, 0.0)
		Events.ui.toast_requested.emit(&"arsenal.toast.not_today", {})


## The infection itself cannot be cheated.
func _can_cheat_death(info: DamageInfo) -> bool:
	return (
		_system != null
		and info.type != ViralBody.LOST_TYPE
		and effect(&"cheat_death") > 0.0
		and _system.cheated_on_day != GameClock.day()
	)


## Only a blow frightens. A bleeding wound would keep the player running for minutes.
func _on_damaged(info: DamageInfo) -> void:
	if is_instance_valid(info.source):
		_hurt_left = ProgressionSystem.tuning().number("skills.hurt_speed_seconds")


func _on_died(entity: Node, info: DamageInfo) -> void:
	if SkillSources.is_foe(entity) and SkillSources.is_by_player(info):
		MeterComponent.of(self, MeterComponent.STAMINA).value += effect(&"kill_stamina")
		_health.heal(effect(&"kill_health"))


## A home without much Heat is overlooked by the first wave of the night.
func _on_night_planned(plan: NightPlan) -> void:
	# Taken out rather than marked as over, because the clock of a sleeper stops at every wave.
	if not plan.waves.is_empty() and plan.conditions.heat < effect(&"hidden_home"):
		plan.waves.remove_at(0)


func _on_used(entity: Node, stack: ItemStack) -> void:
	if entity != _player:
		return
	var healed: float = 0.0
	for use_effect: Dictionary in ItemDef.of(stack).use_effects:
		if use_effect["effect"] == "heal":
			healed += use_effect["amount"] as float
	_health.heal(healed * effect(&"healing"))
