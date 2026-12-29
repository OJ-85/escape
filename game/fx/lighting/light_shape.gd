class_name LightShape
extends RefCounted
## How light falls off with distance and angle. The picture and the exposure value both come
## from here, so an entity is exactly as exposed as it looks.

const TEXTURE_SIZE: int = 256

static var _textures: Dictionary[Vector2, ImageTexture] = {}


## Strength from 0 to 1 at an offset given in shares of the light's radius. Angles in radians.
## A half angle of PI or more lights the full circle.
static func strength(offset: Vector2, half_angle: float, edge: float) -> float:
	var falloff: float = 1.0 - smoothstep(0.0, 1.0, offset.length())
	if half_angle >= PI or falloff <= 0.0:
		return falloff
	var beam: float = 1.0 - smoothstep(half_angle - edge, half_angle, absf(offset.angle()))
	return falloff * beam


## A light texture of this shape, pointing right. Made once per shape.
static func texture(half_angle: float, edge: float) -> ImageTexture:
	var key: Vector2 = Vector2(minf(half_angle, PI), edge if half_angle < PI else 0.0)
	if not _textures.has(key):
		_textures[key] = _draw(key.x, key.y)
	return _textures[key]


## Looks only at pixels that may be lit, and at one half of the picture, because the other half is
## its mirror image. All of them take 20 ms, which stops the game when somebody lights a torch.
static func _draw(half_angle: float, edge: float) -> ImageTexture:
	var pixels: PackedByteArray = PackedByteArray()
	pixels.resize(TEXTURE_SIZE * TEXTURE_SIZE)
	pixels.fill(0)
	var half: float = TEXTURE_SIZE / 2.0
	for y: int in TEXTURE_SIZE >> 1:
		var down: float = (y + 0.5 - half) / half
		var right: float = sqrt(1.0 - down * down)
		var left: float = -right if half_angle >= PI / 2.0 else -down / tan(half_angle)
		var to: int = mini(ceili(right * half + half) + 1, TEXTURE_SIZE)
		for x: int in range(maxi(floori(left * half + half) - 1, 0), to):
			var offset: Vector2 = Vector2((x + 0.5 - half) / half, down)
			var value: int = roundi(strength(offset, half_angle, edge) * 255.0)
			pixels[y * TEXTURE_SIZE + x] = value
			pixels[(TEXTURE_SIZE - 1 - y) * TEXTURE_SIZE + x] = value
	return ImageTexture.create_from_image(
		Image.create_from_data(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_L8, pixels)
	)
