# Roof motion

The course in `traversal/roof_course` exercises the pipe, wall, roof gaps, cable, drop and roll. These rows show the pipe, vault, first gap and zipline in Godot. The final column shows the tick when control returns.

![Four moves on the roof course](../../tools/artrender/player/roof.jpg)

TraversalMotion samples the rig on the traversal clock, including short slides stopped by a wall. It leaves the shadow on the ground as the player rises. A pipe drives a full climbing cycle even when both ends have identical map coordinates. The hand sheds paint on contact. Feet kick up dust and loose roof chips at the end. Interruptions reset the scale, rig and shadow before showing the slip.

The five rendered clips are vault, jump, climb, mantle and grapple. The roll uses the shoulder roll from ART-10. The slower vault, window, landings, slide, drop, cable and slip use puppet tracks. A smashed window on the vault line selects the window pose. The existing stamina test selects the slow vault.

Run [traversal.py](../../tools/artrender/player/traversal.py) in the Blender environment used for the proof. [fallback.py](../../tools/artrender/player/fallback.py) also runs on its own with Python. It projects the joints for costumes which lack a matching sheet. A single-piece leg pivots at the hip toward its boot. The costume test samples each track to check both hip attachments.

The course took 9.1 seconds against a 12-second target with the existing scenario bot. Separate tests check the pose on return of control, shadow location, climbing in place, a hard interruption and an exhausted vault.
