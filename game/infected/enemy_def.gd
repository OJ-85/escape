class_name EnemyDef
extends ContentDef
## A hostile character, from content/enemies. Defaults suit a slow, ordinary infected, so a
## new type only states what makes it different. Every field is explained in the schema.

var name_key: StringName = &""
var scene: String = ""
var team: StringName = &""
var health: float = 1.0

## Optional script that extends InfectedBehaviour, and the numbers only it reads.
var behaviour: String = ""
var params: Dictionary = {}
## Optional scene that replaces the drawn placeholder. See InfectedVisual.
var visual: String = ""
var colour: Color = Color(0.85, 0.83, 0.76)
var radius_m: float = 0.35

var wander_speed_mps: float = 0.6
var investigate_speed_mps: float = 1.4
var chase_speed_mps: float = 2.4
var acceleration_mps2: float = 10.0
var turn_speed_dps: float = 300.0
var daylight_speed: float = 0.5
var dormant_by_day: bool = false

var sight_range_m: float = 12.0
var sight_angle_deg: float = 120.0
var dark_sight_share: float = 0.3
var notice_seconds: float = 0.6
var memory_seconds: float = 5.0
var hearing_threshold: float = 0.0
var wake_loudness: float = 0.3

var attack_damage: float = 18.0
var attack_type: StringName = DamageInfo.BLUNT
var attack_range_m: float = 1.1
var attack_windup_s: float = 0.45
var attack_active_s: float = 0.12
var attack_recover_s: float = 0.7
var attack_lunge_mps: float = 1.5
var attack_knockback_m: float = 0.3
var attack_stagger: float = 20.0

## The body in content/tuning/combat.json: its material, weight and limbs.
var body: StringName = &"default"
var poise: float = 50.0
var stagger_seconds: float = 0.8

var sound_notice: StringName = &""
var sound_attack: StringName = &""
var sound_hurt: StringName = &""
var sound_death: StringName = &""
var sound_step: StringName = &""
## Heard now and then while it suspects nothing.
var sound_call: StringName = &""
## Distance between two steps.
var step_m: float = 0.8


## A number only this type's behaviour script knows.
func param(key: String) -> float:
	if not params.has(key):
		push_error("%s has no param %s" % [id, key])
		return 0.0
	return params[key] as float
