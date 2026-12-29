extends RefCounted
## Writes build/golden/index.html: baseline, result and difference side by side, failures first.

const STYLE: String = """
body { background: #16181a; color: #ddd; font: 15px sans-serif; margin: 24px }
h2 { margin: 32px 0 4px } .fail { color: #ff7b6b } .pass { color: #8bbf8b }
.row { display: flex; gap: 12px } figure { margin: 0; flex: 1 } img { width: 100% }
"""
const FIGURE: String = """
<figure><img src="%s.%s.png" alt="missing"><figcaption>%s</figcaption></figure>
"""
const PAGE: String = """<!doctype html>
<meta charset="utf-8"><title>%s</title><style>%s</style>
<h1>%s</h1>
%s
<h2>Passed</h2><ul>%s</ul>
"""
const IMAGES: Dictionary[String, String] = {
	"baseline": "Baseline", "actual": "Now", "diff": "Changed pixels in red"
}

var _failed: PackedStringArray = []
var _passed: PackedStringArray = []


## `problem` is "" for a case that passed.
func add(case_name: String, problem: String, changed: float) -> void:
	if problem == "":
		_passed.append(
			'<li class="pass">%s (%.3f%% changed)</li>' % [case_name.xml_escape(), changed * 100.0]
		)
		return
	var section: String = '<h2 class="fail">%s</h2><p>%s</p><div class="row">'
	section = section % [case_name.xml_escape(), problem.xml_escape()]
	for kind: String in IMAGES:
		section += FIGURE % [case_name.uri_encode(), kind, IMAGES[kind]]
	_failed.append(section + "</div>")


func html() -> String:
	var title: String = (
		"%d of %d screenshots changed" % [_failed.size(), _failed.size() + _passed.size()]
	)
	return PAGE % [title, STYLE, title, "\n".join(_failed), "\n".join(_passed)]


func save(folder: String) -> void:
	var file: FileAccess = FileAccess.open(folder.path_join("index.html"), FileAccess.WRITE)
	file.store_string(html())
	file.close()
