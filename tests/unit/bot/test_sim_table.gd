extends GutTest

var _rows: Array[Dictionary] = [
	{"seed": 1, "day": 1, "a.loss": 2.0, "a.deaths": 0, "a.unused": 0, "a.enemy": "x,y"},
	{"seed": 1, "day": 2, "a.loss": 4.0, "a.deaths": 1, "a.unused": 0, "a.won": true},
]


func test_csv_has_a_line_for_each_day_and_every_used_column() -> void:
	var lines: PackedStringArray = SimTable.to_csv(_rows).split("\n", false)
	assert_eq(lines.size(), 3)
	assert_eq(lines[0], "seed,day,a.loss,a.deaths,a.enemy,a.won")
	assert_eq(lines[1], '1,1,2.0,0,"x,y",')
	assert_eq(lines[2], "1,2,4.0,1,,1")


func test_the_summary_covers_quiet_days_too() -> void:
	var words: PackedStringArray = _line("a.deaths").split(" ", false)
	assert_eq(Array(words), ["a.deaths", "0.50", "0.00", "1.00"])
	assert_eq(_line("a.enemy"), "", "text has no mean")


func _line(metric: String) -> String:
	for line: String in SimTable.summary(_rows).split("\n"):
		if line.begins_with(metric):
			return line
	return ""
