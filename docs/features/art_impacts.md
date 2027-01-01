# Reading a hit

![Eight successive frames of each impact in Godot](../../tools/artpaint/strikes.jpg)

Read down the columns, one step per 1/24 second. From the left they show flesh, bone, wood, metal, stone, glass, earth, water, block, parry and stagger. The columns isolate [the contact frames](../../game/art/effects/impact_frames.gd) from the longer spray, light and damage reactions. Each frame places four [painted brushes](../../tools/artpaint/recipes/art_41.json) by hand-set distances, thicknesses and angles. The three guard and balance cues differ in shape. Look for an amber curve, a crossing pair of blue strokes and a turning broken ring.

![A hit among ten characters at normal zoom](../../tools/artpaint/contact.jpg)

The third figure in the top row takes the blow from the left. The first burst fixes the point of contact. The foremost bead follows the direction of the blow to a mark 45 cm away. The mark appears after four steps and shares the existing limit on decals. The fourth blood splash from ART-39 now joins the other three. A shove that deals no damage can still show the broken ring without blood. Parrying already gives a cue at the weapon hand, so the block cue is suppressed.

## Choosing the surface

[CombatImpact](../../game/combat/combat_impact.gd) passes the struck entity, limb and guard result through the existing visual event. [ImpactCast](../../game/art/effects/impact_cast.gd) uses the combat profile, door key, window and barricade types and the machine tag. Armour uses metal, and a head hit on an unarmoured body adds bone chips. These are visual conventions. There is no separate bone collider. A wall strike uses the tile just behind the surface normal. Earth and water also respond to landing dust requests. The fallback for an unknown solid tile is stone. A breakable door receives a single contact and does not leave a hole hanging in mid-air when opened.

## At the range

![Five weapons in the same scene under normal lighting](../../tools/artpaint/shot.jpg)

![The same shots with flashes at zero](../../tools/artpaint/shot_calm.jpg)

Read across each row. From the top are pistol, shotgun, rifle, crossbow and flare gun. The test fires all five together, so the lights overlap. The camera samples frames 0, 4, 10, 24, 44 and 64 at 60 Hz. The actors hold an aim pose to isolate the effects.

The barrel tip on the held sprite supplies the visual origin when available. The ray, noise, exposure and timing stay where they were. A shotgun fires eight pellets but ejects one casing. The ejection delays approximate the slide, pump and bolt movements. The flare gun's spent case is timed from discharge, independent of reloading. The flare itself lands and burns, leaving its existing scorch. The crossbow shows a short bolt trail and a narrow puncture. It has no muzzle flame or brass. Wall marks share the blood and scorch limit. No casing becomes a pickup or a source of noise.

At zero flashes, short lights, additive sparks and the bright muzzle tips disappear. Tracers dim. Smoke, casing movement and the drawn shapes remain. The landed flare still burns. The comparisons are visual checks in Godot with no sound. They do not measure recognition time with players.
