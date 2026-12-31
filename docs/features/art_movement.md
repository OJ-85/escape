# Moving the line worker

[ART-10](../art/backlog.md#art-10--the-player-body-and-moving) adds five clips to the four movement clips from the Millrace proof. These are all nine player movements in the [approved release cut](../art/proof_scope.csv).

The hips lead the first step, the heel reaches out to brake and the free hand drops when crouched. The buckle and two pockets sit below the pack. In the roll the left shoulder goes down first, the chin tucks and the boots clear the helmet. The script solves knees and elbows before rotating the body and calculating the lowest support.

## Playback

- The rig starts and stops from measured travel. PlayerLook watches for a reversal greater than 100 degrees, allowing for the short pause as velocity crosses zero.
- The motor chooses the dodge direction. Only the visual turns, including when a stationary dodge goes backwards. The 0.45 second source is retimed to the existing 0.25 second move. Dodge distance, invulnerability and stamina are unchanged.
- At rest the player braces a hand low when exhausted or badly hurt. The first posture rocks with breathing, the second favours one side. Aiming and blocking take precedence.
- The player visual draws one step above equipment on the same level. The Orchard Farm radio otherwise hides the player in the ART-01 survey.

## Rebuild and review

Use the [renderer environment](art_render.md) and run from the project root. Append clip names to rebuild just those movements. Keep the existing art_07 manifest because the entire rig shares one index.

```sh
PYTHONPATH=tools/artgen:tools/artrender OPENBLAS_NUM_THREADS=1 .tools/artrender/bin/python tools/artrender/player/movement.py
make import
python3 tools/art/motion/motion.py player dodge build/roll
make export-web
python3 tools/artrender/pack.py
```

The five strips add 106 poses. The unit test cuts from every frame of the sprint into the turn at both 24 and 60 Hz. It checks the first frame of the blend for six joints in rig space. Run drift measured under 0.1 mm during contact. A survey of 25 landmarks in three lighting conditions checks visibility. A timed human recognition study remains open.

The full inventory still lists the four deferred clips idle_tired, jog, crouch_walk and stagger_back. The current build combines postures with the existing gaits. Keep the six puppet parts for unrendered actions and disguises.

![Godot comparison and action strips](../../tools/artrender/player/movement.jpg)

![Orchard Farm before and after the drawing order correction](../../tools/artrender/player/orchard.jpg)
