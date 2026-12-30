extends Node
## Command line front of the balance model. Use it through tools/balance/run.sh.

const DEFAULTS: Dictionary[String, String] = {"runs": "400", "out": "", "player": ""}
const METRICS: Array[String] = [
	"escaped",
	"day_of_escape",
	"deaths",
	"first_death_day",
	"bare_days",
	"supply",
	"act1_day",
	"act1_deaths",
]


func _ready() -> void:
	var options: Dictionary[String, String] = DEFAULTS.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not DEFAULTS.has(parts[0]):
			printerr("Unknown option %s. Known: %s" % [argument, ", ".join(DEFAULTS.keys())])
			get_tree().quit(2)
			return
		options[parts[0]] = parts[1]
	var report: BalanceReport = BalanceReport.new()
	var lines: PackedStringArray = ["mode," + ",".join(METRICS)]
	var faults: PackedStringArray = []
	for mode: StringName in RunMode.MODES:
		var metrics: Dictionary[String, float] = report.measure(
			mode, options["runs"].to_int(), options["player"]
		)
		var cells: PackedStringArray = [String(mode)]
		for metric: String in METRICS:
			cells.append("%.2f" % metrics[metric])
		lines.append(",".join(cells))
		faults.append_array(report.faults(mode, metrics))
	print("\n".join(lines).replace(",", "\t"))
	if options["out"] != "":
		var file: FileAccess = FileAccess.open(options["out"], FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
	for fault: String in faults:
		print("OUTSIDE  " + fault)
	print("%d numbers are outside their bands" % faults.size())
	get_tree().quit(mini(faults.size(), 1))
