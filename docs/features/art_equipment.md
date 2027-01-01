# Equipment at the hand socket

![Original and replacement pictures on the player](../../tools/artpaint/hand.jpg)

Read across each grid in [ART-54 order](../art/assets.csv). The upper grid is the old art. The lower one has 24 paintings and seven Blender studies. The camera shows 64 pixels per metre, the same as a 30-metre view at 1920 pixels. The poses use the right hand for comparison, including the torch normally carried on the left. The short knives still need a close look, particularly at dusk. There has been no timed recognition trial.

![Day, dusk, beam and grey comparison](../../tools/artpaint/hand_light.jpg)

The lighting comparison uses a fixed background, the rig's own material, directional light and a lamp per example. The last panel is a desaturated low-light capture.

## Condition and fittings

![Clean, scuffed, worn and stained in each half row](../../tools/artpaint/states.jpg)

The gun or tool keeps its original texture, normals and shine. A transparent layer follows the painted pixels. Scuffs appear below the existing weakening threshold and spread below the jam threshold. A melee blow on a combat body stains the business end, or the stock of a gun. Shoves and blocks leave it clean. The stain lasts for this draw, clearing on stow or full repair. It adds no save state. The torch and scavenger pipe have no weapon condition in play. Their variations here exercise the same script.

![Pistol, shotgun, rifle, flare gun and crossbow moving parts with fittings below](../../tools/artpaint/parts.jpg)

The first four columns show the parts at rest and at increasing travel. The fifth combines wear, a laser and a suppressor. WeaponMechanism cuts each part from the lit picture and moves the matching portion of the overlay. The stirrup stays under the player's boot as the string returns. The laser fitting has an amber lens. The suppressor extends the outline. Neither changes the origin of a shot.

Below are the twelve fittings at detail and play size. The first row shows wire, tape, coil and burn wrap. The next shows ultraviolet, suppressor, laser and magazine. The last shows weight, core, caustic edge and serrations. Their placement follows the grip and length. They are small symbolic additions, particularly on the pistol.

## Rebuilding the studies

The [recipes](../../tools/artpaint/recipes/art_54.json) record the paintings and the original silhouettes at commit 62aa3bc. The [studio script](../../tools/artpaint/recipes/art_54.py) covers the crossbow, hatchet, machete, nail bat, pistol, rifle and shotgun. Run it from the root with the renderer installed.

```sh
PYTHONPATH=tools/artgen:tools/artpaint:tools/artrender .tools/artrender/bin/python tools/artpaint/recipes/art_54.py
make import validate
```
