"""Every colour the generators may start from. The reasons are in docs/style/README.md."""


def rgb(code: str) -> tuple[float, float, float]:
    return tuple(int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4))


INK = rgb("14130f")  # outlines and holes, never pure black

# Ground
ASPHALT = rgb("4b4c4d")
CONCRETE = rgb("7d7a70")
DIRT = rgb("5c4d3c")
GRASS = rgb("646142")
GRASS_DRY = rgb("8b7e53")
GRAVEL = rgb("77726a")
TAR = rgb("3f3e40")
PAINT = rgb("b3ab95")
PAINT_YELLOW = rgb("a98a45")

# Buildings and furniture
WOOD = rgb("7a5f45")
WOOD_DARK = rgb("4d3b2c")
WOOD_PALE = rgb("9a8162")
BRICK = rgb("7a4c3b")
PLASTER = rgb("8d8874")
LINO = rgb("8a8a76")
LINO_DARK = rgb("55594f")
CLOTH_GREEN = rgb("59614c")
CLOTH_BLUE = rgb("4c5a66")
CLOTH_BROWN = rgb("6a5444")
LINEN = rgb("9c9582")

# Metal, rubber and glass
STEEL = rgb("73777a")
STEEL_DARK = rgb("44484b")
RUST = rgb("74452d")
RUBBER = rgb("2b2a2a")
GLASS = rgb("2f3a40")
CAR_TEAL = rgb("4f6a68")
CAR_CREAM = rgb("988d73")
HAZARD = rgb("b06a2c")

# People. The player is the only warm ochre in the game.
JACKET = rgb("8f6238")
JACKET_DARK = rgb("6d4626")
HELMET = rgb("c79a3e")
DENIM = rgb("454f5c")
LEATHER = rgb("4a3728")
SKIN = rgb("a87c5e")
REFLECTOR = rgb("a9b0b2")

# Reserved: bone white is infection, red is damage, violet is ultraviolet safety.
BONE = rgb("d6cfba")
BONE_SHADE = rgb("9d9482")
BRUISE = rgb("6b5a62")
BLOOD = rgb("6e1512")
BLOOD_DARK = rgb("390c0b")
UV = rgb("8d6bff")
