# People who fight

The head checks a lane while the feet keep travelling. Patrols keep the weapon low. A fighter protects the weapon when changing direction and uses the free hand to signal. A fleeing fighter looks back. The two builds share the same six moving targets. A persistent actor's save ID selects the build, phase and tempo without drawing from the simulation's random streams.

![Five outfits in day and night lighting, with both builds and a game-scale row](../../tools/artrender/human/night.jpg)

From left to right, look for the trooper's paired pale bars and long rifle, the scavenger's orange ties and capped pipe, the gunman's ochre brim and short pistol, the Ferryman's blue-green ring and the acolyte's pale hood seam and knife. The first two rows in each light are enlarged 4.1 times. The last row uses the game's scale. The barrel almost disappeared in the first night capture. A thin highlight on the metal now separates it from the pavement. These are staged Godot captures under a dim blue ambient light. No timed recognition study was run.

Four roles have fighting definitions. Ferrymen appear as NPCs. The review shows their unarmed look on the same skeleton. This change gives them no new AI, equipment or hostility.

## What drives the motion

The hand signal follows joining a squad. Entering cover lowers the body and peeking switches to short steps. A shot starts recoil and the existing gun's reload length sets the animation time. A stagger interrupts the call or reload. The gun restarts its reload on recovery. Surrender clears the hand. The acolyte uses the knife thrust on its existing attack clock. The sandbox also has alternatives such as the heavy attack, shove, knockdown and rise that the current fighters do not request.

![Six samples of every equipped track in Godot](../../tools/artrender/human/strip.jpg)

All six authored strike peaks are within 2 ms of their marks on the base puppet, and planted foot drift is below a millimetre on all five sampled gaits. The 32-sample strips report twelve rate warnings on longer movements. A 60 Hz check found no half-second stalls. The yard scenarios check cover, stepping out, rifle and pistol fire, reloading after a stagger, surrender and silencing the Choir.

## Separate render review

The [release cut](../art/proof_scope.csv) keeps these movements on puppets. The optional Blender source uses a single skeleton with two builds in each of five outfits. Use the [render setup](art_render.md) with one fresh output directory per outfit.

```sh
python3 tools/artrender/human/tracks.py
make import validate
make unit scenario FEATURE=humans
python3 tools/art/motion/motion.py human patrol build/fighter-patrol
export PYTHONPATH=tools/artgen:tools/artrender
.tools/artrender/bin/python tools/artrender/human/preview.py ../fighter-review
.tools/artrender/bin/python tools/artrender/human/preview.py ../fighter-alt patrol --look gunman --woman
python3 tools/validate/check_art_render.py ../fighter-review
python3 tools/validate/check_art_render.py ../fighter-alt
```

Copy the first output's `assets`, `content` and `tools` to a disposable checkout, import and repeat the motion command under a display. The first run kept the boot down through part of its return. Lifting at the end of each leg's contact interval brought the worst sampled drift down to 0.1 mm. The six strike errors are at most 15 ms. The full trooper has 1,014 poses. The other nine builds were checked on the 28-frame patrol. All 388 file and clip records validated.

![The optional trooper in the motion sandbox without held objects](../../tools/artrender/human/optional.jpg)

![Ten patrols in Godot, two rows per build](../../tools/artrender/human/patrol.jpg)
