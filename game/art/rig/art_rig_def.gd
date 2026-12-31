class_name ArtRigDef
extends ContentDef
## A cut-out character from content/rigs: its parts, its arms and how they move.
## The format is explained in docs/style/rigs.md.

const BODY: StringName = &"body"

var parts: Array[Dictionary] = []
var arms: Array[Dictionary] = []
var gaits: Array[Dictionary] = []
var animations: Array[Dictionary] = []
var shadow_m: float = 0.0
var lean: float = 0.0
var looks: Dictionary = {}
var frames: String = ""
var baked: Dictionary[StringName, Dictionary] = {}

## Index of everything an animation can move.
var targets: Dictionary[StringName, int] = {}
## Null for a creature that always looks the same.
var wardrobe: ArtRigWardrobe = null
var clips: Dictionary[StringName, ArtRigAnimation] = {}


## The JSON array called clips and the runtime clip lookup share a name.
func populate(data: Dictionary) -> void:
	var fields: Dictionary = data.duplicate()
	for entry: Dictionary in data.get("clips", []):
		baked[StringName(entry["name"] as String)] = entry
	fields.erase("clips")
	super(fields)


func _loaded() -> void:
	targets[BODY] = 0
	for piece: Dictionary in parts + arms:
		targets[StringName(piece["name"] as String)] = targets.size()
	if not looks.is_empty():
		wardrobe = ArtRigWardrobe.new(looks)
	for data: Dictionary in animations:
		clips[StringName(data["name"] as String)] = ArtRigAnimation.new(data, targets)
	for key: StringName in baked:
		var row: Dictionary = baked[key]
		if not clips.has(key):
			var stub: Dictionary = row.duplicate()
			stub["tracks"] = []
			stub["mode"] = {"loop": "stance", "gait": "gait", "hold": "hold"}.get(
				row["mode"], "action"
			)
			clips[key] = ArtRigAnimation.new(stub, targets)
		var timing: ArtRigAnimation = clips[key]
		timing.seconds = row["seconds"]
		timing.stride = Units.m(row["stride_m"] as float)
		timing.strike = row["strike"]
		if timing.strike > 0.0 and timing.drawn == 0.0:
			timing.drawn = timing.strike * 0.5
	for gait: Dictionary in gaits:
		if not clips.has(StringName(gait["animation"] as String)):
			push_error("%s has no animation '%s'" % [id, gait["animation"]])


## The two gaits around a speed in metres per second, and the share of the second one.
func gait_at(speed_mps: float) -> Dictionary:
	var last: int = gaits.size() - 1
	for index: int in last:
		var low: float = gaits[index]["speed_mps"]
		var high: float = gaits[index + 1]["speed_mps"]
		if speed_mps < high or index == last - 1:
			return {
				"low": StringName(gaits[index]["animation"] as String),
				"high": StringName(gaits[index + 1]["animation"] as String),
				"share": clampf(inverse_lerp(low, high, speed_mps), 0.0, 1.0),
			}
	return {}


func sheet_id(clip: StringName, layer: String, look: String, half: bool) -> StringName:
	var base := "%s.%s.%s" % [frames, clip, layer]
	var suffix := "_web" if half else ""
	if look != "" and Assets.has(StringName(base + "_" + look + suffix)):
		base += "_" + look
	return StringName(base + suffix)
