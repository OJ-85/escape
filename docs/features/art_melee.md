# Melee in motion

The light blow now tells the five families apart. Read down the columns for the previous light strike, the new windup, contact and the contact silhouette. The first row uses the old swing choices on the current Godot rig.

![Knife stab, club sweep, axe backhand, hammer overhead and spear thrust](../../tools/artrender/player/melee.jpg)

Weapon pictures stay on the right hand. The faint stroke behind the tip keeps at most 68 ms and 58 cm of world travel. Changing hands, staggering or cancelling clears it. The player draws on taking a melee weapon and settles into guard. Blocking raises the hands. A parry turns the blow aside, a blocked hit recoils and the existing break stagger knocks the guard down. A full charge trembles. A missed heavy attack overbalances for the existing miss recovery.

The first pack has four rendered clips here. Light was in the proof. Rebuild guard, heavy and shove with [melee.py](../../tools/artrender/player/melee.py) in the same Blender environment as the proof. The five family swings have foot tracks on the puppet rig. It also supplies block, block hit, parry, draw, stow and miss recovery. Full charge holds the weapon's drawn pose. These twelve remain listed for later rendering.

The player unit tests run all five types of blow for each family at its configured windup. Scenarios check equip, guard, contact trails and recovery after missing. The swing table is the only change to combat tuning. The pictures and trail have no collision shapes.
