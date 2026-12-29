class_name SimTable
extends RefCounted
## Turns the rows of simulations into CSV and into a short summary.


## The columns of all rows, in the order in which they first appear. Counts that are zero on
## every day are left out.
static func columns(rows: Array[Dictionary]) -> PackedStringArray:
	var is_used: Dictionary[String, bool] = {}
	for row: Dictionary in rows:
		for column: String in row:
			var is_zero: bool = is_same(row[column], 0)
			is_used[column] = is_used.get(column, false) or not is_zero
	return is_used.keys().filter(func(column: String) -> bool: return is_used[column])


## A day without a value leaves its cell empty.
static func to_csv(rows: Array[Dictionary]) -> String:
	var names: PackedStringArray = columns(rows)
	var lines: PackedStringArray = [",".join(names)]
	for row: Dictionary in rows:
		var cells: PackedStringArray = []
		for column: String in names:
			cells.append(_cell(row.get(column, "")))
		lines.append(",".join(cells))
	return "\n".join(lines) + "\n"


## The mean, lowest and highest value of every column of numbers. Yes is 1 and no is 0.
static func summary(rows: Array[Dictionary]) -> String:
	var lines: PackedStringArray = [
		"%-32s %10s %10s %10s" % ["metric", "mean", "lowest", "highest"]
	]
	for column: String in columns(rows):
		var values: Array[float] = []
		for row: Dictionary in rows:
			var value: Variant = row.get(column)
			if value is float or value is int or value is bool:
				values.append(float(value))
		if values.is_empty() or column in ["seed", "day"]:
			continue
		var total: float = values.reduce(
			func(sum: float, value: float) -> float: return sum + value
		)
		var numbers: Array = [column, total / values.size(), values.min(), values.max()]
		lines.append("%-32s %10.2f %10.2f %10.2f" % numbers)
	return "\n".join(lines)


static func _cell(value: Variant) -> String:
	if value is float:
		return str(snappedf(value as float, 0.001))
	if value is bool:
		return "1" if value else "0"
	var text: String = str(value)
	return '"%s"' % text.replace('"', '""') if text.contains(",") or text.contains('"') else text
