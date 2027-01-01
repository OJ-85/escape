class_name ShaderWarmup
extends SubViewport
## Draws every shader of the world once behind the loading screen. The graphics driver builds a
## shader when it is first drawn, which would otherwise stop the game at the first rain, the
## first lamp or the first bite.

const SHADERS: Array[Shader] = [
	preload("res://game/art/rig/fabric.gdshader"),
	preload("res://game/fx/fire/hazard.gdshader"),
	preload("res://game/fx/life/crown.gdshader"),
	preload("res://game/fx/lighting/creature.gdshader"),
	preload("res://game/fx/lighting/sight_memory.gdshader"),
	preload("res://game/fx/lighting/sky_shadows.gdshader"),
	preload("res://game/fx/post/post.gdshader"),
	preload("res://game/fx/weather/pool.gdshader"),
	preload("res://game/fx/weather/weather_air.gdshader"),
	preload("res://game/fx/weather/weather_ground.gdshader"),
	preload("res://game/fx/weather/weather_ground_dry.gdshader"),
	preload("res://game/photo/photo.gdshader"),
	preload("res://game/viral/ui/viral_screen.gdshader"),
	preload("res://game/worldgen/region_ground.gdshader"),
	preload("res://game/worldmap/world_map_paper.gdshader"),
]
const SIDE: int = 16
const FRAMES: int = 2

static var _is_done: bool = false


## Once per start of the game. Nothing to do without a screen.
static func run(tree: SceneTree) -> void:
	if _is_done or DisplayServer.get_name() == "headless":
		return
	_is_done = true
	var room: ShaderWarmup = ShaderWarmup.new()
	tree.root.add_child(room)
	for _frame: int in FRAMES:
		await tree.process_frame
	room.queue_free()


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	world_2d = World2D.new()
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# Lit and unlit are two versions of the same shader.
	for is_lit: bool in [false, true]:
		_add_sheet(null, is_lit)
		for shader: Shader in SHADERS:
			var material: ShaderMaterial = ShaderMaterial.new()
			material.shader = shader
			_add_sheet(material, is_lit)
	var sun: DirectionalLight2D = DirectionalLight2D.new()
	add_child(sun)
	var lamp: PointLight2D = PointLight2D.new()
	lamp.texture = LightShape.texture(PI, 0.0)
	lamp.shadow_enabled = true
	lamp.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	add_child(lamp)


func _add_sheet(material: Material, is_lit: bool) -> void:
	var sheet: ColorRect = ColorRect.new()
	sheet.size = Vector2(SIDE, SIDE)
	sheet.material = material
	sheet.light_mask = 1 if is_lit else 0
	add_child(sheet)
