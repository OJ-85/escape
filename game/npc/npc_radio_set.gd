class_name NpcRadioSet
extends Node2D
## A radio that reaches someone far away. The hideout and maps place it.

const LAMP: Color = Color("#ff5a36")
const SPRITE: StringName = &"sprite.world.radio_set"
const LAMP_AT: Vector2 = Vector2(4.5, -5.5)
const LAMP_SIZE: float = 1.6
## Quick while somebody has something new to say, slow otherwise.
const CALLING_SECONDS: float = 0.8
const RESTING_SECONDS: float = 4.0
const SEEN_WITHIN_M: float = 7.0
const LIT_SECONDS: float = 0.35

@export var npc_id: StringName = &""
## Such as power. An unpowered radio stays silent.
@export var is_on: bool = true

var _lamp: Node2D = null
var _is_calling: bool = false
## Seconds since the lamp was lit last, and until the next look at who is calling.
var _age: float = 0.0
var _until_look: float = 0.0

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	var sprite: Sprite2D = Assets.sprite(SPRITE)
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	# A lamp is seen in the dark too, so it ignores the light around it.
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lamp = Node2D.new()
	_lamp.material = glow
	_lamp.position = LAMP_AT
	# Above the grey that covers what the player does not look at, or nobody would turn around.
	_lamp.z_as_relative = false
	_lamp.z_index = SightOverlay.Z + 1
	_lamp.draw.connect(_draw_lamp)
	add_child(_lamp)


func _process(delta: float) -> void:
	_age += delta
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = CALLING_SECONDS
		var opener: DialogueDef = DialogueDef.opener_of(npc_id)
		_is_calling = opener != null and opener.priority > 0
	var pause: float = CALLING_SECONDS if _is_calling else RESTING_SECONDS
	if _age >= pause:
		_age = 0.0
	_lamp.visible = is_on and _age < LIT_SECONDS and _is_player_near()


## In the same room, more or less, because the lamp would shine through walls.
func _is_player_near() -> bool:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	return (
		player != null
		and LevelBody.level_of(player) == LevelBody.level_of(self)
		and player.global_position.distance_to(global_position) <= Units.m(SEEN_WITHIN_M)
	)


func _draw_lamp() -> void:
	_lamp.draw_circle(Vector2.ZERO, LAMP_SIZE * 3.0, Color(LAMP, 0.18))
	_lamp.draw_circle(Vector2.ZERO, LAMP_SIZE * 1.8, Color(LAMP, 0.35))
	_lamp.draw_circle(Vector2.ZERO, LAMP_SIZE, LAMP)


func _on_interacted(_actor: Node) -> void:
	var opener: DialogueDef = DialogueDef.opener_of(npc_id) if is_on else null
	if opener == null:
		Services.audio.play_on(NpcRadio.STATIC, self)
		Events.ui.toast_requested.emit(&"npc.radio.silence" if is_on else &"npc.radio.dead", {})
		return
	NpcRadio.current(get_tree()).hush(npc_id)
	DialogueStage.current(get_tree()).open(opener.id, npc_id)
