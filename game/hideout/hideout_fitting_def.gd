class_name HideoutFittingDef
extends ContentDef
## Something the player sets up in a hideout, from content/hideout: a trap or a lamp.

var name_key: StringName = &""
var scene: String = ""
var sprite: StringName = &""
## How it looks when it needs work before it can act again.
var sprite_spent: StringName = &""
## The item it is set up from, and that taking it down gives back.
var item: StringName = &""
## Watts it draws from the generator. Zero needs no power.
var load_w: float = 0.0

## How near an infected has to come, between centres.
var trigger_m: float = 0.5
## Hits everything this near when it goes off. Zero hits only what set it off.
var burst_m: float = 0.0
var damage: float = 0.0
var damage_type: StringName = DamageInfo.PIERCE
var stagger_s: float = 0.0
var cooldown_s: float = 0.0
## How often it goes off before it needs work. Zero is without limit.
var uses: int = 0
var rearm_item: StringName = &""
var rearm_count: int = 0
var sound: StringName = &""
var effect: StringName = &""
