extends ColorRect
## Draws a shader, or a broken version of it that still compiles.


func golden_setup(params: Dictionary) -> void:
	if params.get("broken", false):
		(material as ShaderMaterial).shader = load(
			"res://tests/golden/_harness/self_check/broken.gdshader"
		)
