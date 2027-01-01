# ART-24 · Wounds and the dead

[Previous falls at 298d4dd](../../tools/artrender/wounds/before.jpg) show the same cast and no variation among the ten Husks.

[Godot comparison](../../tools/artrender/wounds/live.jpg) shows four groups of three rows. Read down for wounds, falling, settled and nine seconds later. Each group starts with ten of the same Husk facing the same way, followed by two each of Husk, Sprinter, Crawler, Shrieker and human. The last row keeps the injured figures alive.

## While alive

CombatBody listens for actual damage. Blunt hits, bites, cuts and punctures put an existing blood painting on the struck part. A repeated hit replaces its direction. Blocks, burns and damage over time leave no new mark. The marks follow the head, torso, feet or forearms on either kind of rig. The limb system records a pair of limbs together, so the impact point or incoming direction selects a side. On loading an old break the left arm hangs by default. Splashes are transient.

A broken arm trails the shoulder. Broken legs use the existing crawl or trail behind the hips on a rig without one. Actions take precedence so attacks and paired contacts keep their timing. Restoration removes the marks and injury pose. The player profile has no breakable limbs. There is no reduced blood setting.

## Falling and resting

Scripted death scenes such as the Den Mother retain their own choreography. For ordinary deaths the incoming direction selects front or rear. Shots fall faster and a heavy swing, strong push or explosion can throw the body around. Rigs with a separate jointed blast fall use it when there is no directional sheet. Five successive finishes vary timing, turn and hip angle on rendered layers or elbow, head and knee positions on jointed figures. The sequence uses no gameplay randomness and adds no sheets to the approved pack.

After the initial push, a capsule tests eight directions against walls, low obstacles and gaps on this floor. It turns only the drawing. Outstretched hands can still overlap scenery, and if no direction fits, the natural fall wins.

After settling, a single transparent 160 by 160 render target keeps the last pose, wardrobe, shadow and marks. A single RGBA8 colour buffer takes 100 KiB. No CPU readback is needed. The temporary parts are freed after one draw. The original rig remains hidden and stopped until its owner expires. The image darkens over nine seconds. Procedural trim drawn by hand on top of a sprite is omitted from the frozen copy. Headless runs stop at the final pose. Death still disables the hurtbox and collision, with the original 20 and 90 second lifetimes for infected and humans.

## Repeat the comparison

Run from the root after import with a display or Xvfb.

```sh
.tools/godot/godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1610x630 res://tools/artrender/wounds/review.tscn
```

The scene writes four frames to `build/fall24_*.png` and verifies that twenty visible bodies have stopped drawing their parts and darkened. The combat scenario checks ten consecutive identical kills using the final foot coordinates in the rig's own frame, so merely turning the same pose cannot pass it.
