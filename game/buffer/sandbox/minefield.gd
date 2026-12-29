extends HumansSandbox
## A field of mines between the player and the far side. Walk slowly and look for the marks.

const ROWS: int = 5
const COLUMNS: int = 7
const GAP_M: float = 2.6

var mines: Array[MilitaryMine] = []


func _ready() -> void:
	super()
	for row: int in ROWS:
		for column: int in COLUMNS:
			var shift: float = GAP_M / 2.0 if row % 2 == 1 else 0.0
			var at_m: Vector2 = Vector2(2.0 + column * GAP_M + shift, (row - ROWS / 2.0) * GAP_M)
			add_mine(at_m)


func add_mine(at_m: Vector2) -> MilitaryMine:
	var mine: MilitaryMine = MilitaryMine.create(StringName("sandbox.mine.%d" % mines.size()))
	mines.append(mine)
	world.spawn(mine, at_m * Units.PER_METRE, Layers.Level.STREET)
	return mine
