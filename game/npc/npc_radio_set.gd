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
const LIT_SECONDS: float = 0.35

@export var npc_id: StringName = &""
## Such as power. An unpowered radio stays silent.
@export var is_on: bool = true

var _lamp: Node2D = Node2D.new()
var _is_calling: bool = false
## Starts with a look at who is calling.
var _age: float = INF

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	var sprite: Sprite2D = Assets.sprite(SPRITE)
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	# A lamp is seen in the dark too, so it ignores the light around it.
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lamp.material = glow
	_lamp.position = LAMP_AT
	_lamp.z_index = 1
	_lamp.draw.connect(_draw_lamp)
	add_child(_lamp)


func _process(delta: float) -> void:
	_age += delta
	var pause: float = CALLING_SECONDS if _is_calling else RESTING_SECONDS
	if _age >= pause:
		_age = 0.0
		var opener: DialogueDef = DialogueDef.opener_of(npc_id)
		_is_calling = opener != null and opener.priority > 0
	_lamp.visible = is_on and _age < LIT_SECONDS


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
