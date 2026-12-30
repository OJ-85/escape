class_name CombatFeedback
extends Node
## Answers the player's hands: a tick and a glint when a charge is full, a gasp when there is no
## breath left for a blow, and a ring of steel for a parry.

const READY: StringName = &"sfx.combat.ready"
const PARRY: StringName = &"sfx.combat.parry"
const GASP: StringName = &"sfx.player.gasp"
const READY_FX: StringName = &"fx.combat.ready"
const PARRY_FX: StringName = &"fx.combat.parry"

var _player: Node2D = null
var _melee: MeleeAttacker = null
var _is_ready: bool = false
var _until_gasp: float = 0.0


func _ready() -> void:
	_player = Components.entity_of(self) as Node2D
	_melee = MeleeAttacker.of(_player)
	_melee.exhausted.connect(_on_exhausted)
	_melee.parried.connect(_on_parried)


func _physics_process(delta: float) -> void:
	_until_gasp -= delta
	var is_full: bool = _melee.charge_share() >= 1.0
	if is_full and not _is_ready:
		Services.audio.play_ui(READY)
		_show(READY_FX, _hand())
	_is_ready = is_full


func _on_exhausted() -> void:
	(Events.domain(&"melee") as MeleeEvents).refused.emit(_player)
	# Hammering the button must not make a choir of it.
	if _until_gasp <= 0.0:
		_until_gasp = CombatDamage.tuning().number("feedback.gasp_rest_seconds")
		Services.audio.play_ui(GASP)


func _on_parried(attacker: Node) -> void:
	(Events.domain(&"melee") as MeleeEvents).parried.emit(_player, attacker)
	Services.audio.play_at(PARRY, _player.global_position, LevelBody.level_of(_player))
	_show(PARRY_FX, _hand())


func _show(effect: StringName, at: Vector2) -> void:
	Events.fx.effect_requested.emit(effect, at, LevelBody.level_of(_player), {})


## Where the weapon is on the picture.
func _hand() -> Vector2:
	var rig: ArtRig = _player.get_node_or_null(^"Visual") as ArtRig
	return rig.socket(&"hand_r").global_position if rig != null else _player.global_position
