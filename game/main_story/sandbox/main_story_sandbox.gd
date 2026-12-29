extends Sandbox
## Every place and person of acts 2 and 3 on one empty field, a row for each region, so the
## story can be played before the regions are built. `quest start quest.main.terminal` begins it.

const ROW_M: float = 12.5
const STEP_M: float = 5.0
## Who lives where, in the order of the rows of places.
const PEOPLE: Array[Array] = [
	[&"npc.main.osei", &"npc.main.tran", &"npc.main.sayre"],
	[&"npc.main.brandt", &"npc.main.kowal"],
	[&"npc.main.lindqvist", &"npc.main.aurel", &"npc.main.solvay"],
	[&"npc.main.hale", &"npc.main.reyes", &"npc.main.wren"],
]


func _ready() -> void:
	super()
	var people: NpcSystem = NpcSystem.current(get_tree())
	for row: int in PEOPLE.size():
		for index: int in PEOPLE[row].size():
			var at: Vector2 = Vector2(Units.m(9.0 + STEP_M * index), Units.m(ROW_M * row - 5.0))
			people.add(PEOPLE[row][index] as StringName, StorySpot.at(at, Layers.Level.STREET))
	people.update()
	var radio: NpcRadioSet = (
		(load("res://game/npc/npc_radio_set.tscn") as PackedScene).instantiate() as NpcRadioSet
	)
	radio.npc_id = &"npc.act1.wren"
	world.spawn(radio, Vector2(-Units.m(4.0), 0.0), Layers.Level.STREET)


## `talk` names a conversation to open, and the picture is of its first line.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	Settings.set_value(DialogueScreen.REVEAL, false)
	super(params)
	if params.has("talk"):
		var def: DialogueDef = DialogueDef.find(StringName(params["talk"] as String))
		DialogueStage.current(get_tree()).open(def.id, def.npc)
		DialogueStage.current(get_tree()).screen.show_now()
