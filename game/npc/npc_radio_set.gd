class_name NpcRadioSet
extends Node2D
## A radio that reaches someone far away. The hideout and maps place it.

@export var npc_id: StringName = &""
## Such as power. An unpowered radio stays silent.
@export var is_on: bool = true

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	var opener: DialogueDef = DialogueDef.opener_of(npc_id) if is_on else null
	if opener == null:
		Services.audio.play_on(NpcRadio.STATIC, self)
		Events.ui.toast_requested.emit(&"npc.radio.silence" if is_on else &"npc.radio.dead", {})
		return
	DialogueStage.current(get_tree()).open(opener.id, npc_id)
