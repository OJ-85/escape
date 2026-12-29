class_name SkillBlows
extends Node
## What perks and gear do to the player's own blows. A child of SkillBody.

const ARC: String = "arc_degrees"

var _skills: SkillBody = null
var _frenzy_left: float = 0.0


func _init(skills: SkillBody) -> void:
	_skills = skills


func _ready() -> void:
	var melee: MeleeAttacker = MeleeAttacker.of(self)
	# WeaponHands and ViralBody set the scale at the same signal, and were added earlier.
	melee.move_started.connect(_on_move_started)
	melee.move_landed.connect(_on_move_landed)
	Events.combat.entity_died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_frenzy_left -= delta


func _on_move_started(move: StringName) -> void:
	var moveset: MeleeMoveset = MeleeAttacker.of(self).moveset
	moveset.damage_scale *= _skills.effect(&"melee_damage") * _factor_of(move) * _rage()
	moveset.stagger_bonus = _skills.effect(&"stagger_damage")
	moveset.extra[ARC] = _skills.effect(&"arc")


func _factor_of(move: StringName) -> float:
	match move:
		MeleeMoveset.LIGHT_FINISHER:
			return _skills.effect(&"finisher_damage")
		MeleeMoveset.HEAVY, MeleeMoveset.CHARGED:
			return _skills.effect(&"heavy_damage")
	return 1.0


## Being close to death and having just killed somebody.
func _rage() -> float:
	var health: HealthComponent = HealthComponent.of(self)
	var result: float = 1.0
	if health.health < health.max_health * _number("last_stand_below"):
		result += _skills.effect(&"last_stand")
	if _frenzy_left > 0.0:
		result += _skills.effect(&"kill_frenzy")
	return result


func _on_move_landed(target: Node, info: DamageInfo) -> void:
	var is_cut: bool = (
		info.amount > 0.0
		and info.meta.get(CombatDamage.META_MOVE) != MeleeMoveset.SHOVE
		and not CombatImpact.was_blocked(info)
	)
	var chance: float = _skills.effect(&"bleed_blows")
	if is_cut and chance > 0.0 and Rng.stream(&"skills").randf() < chance:
		WeaponHit.wound(target, CombatWounds.BLEEDING, info.source)


func _on_died(entity: Node, info: DamageInfo) -> void:
	if SkillSources.is_foe(entity) and SkillSources.is_by_player(info):
		_frenzy_left = _number("frenzy_seconds")


func _number(key: String) -> float:
	return ProgressionSystem.tuning().number("skills." + key)
