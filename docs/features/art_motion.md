# Inspecting movement

With the imported project open a sandbox with a moving lamp. Speed 0 freezes the first pose and negative speed runs backwards.

```sh
make run ARGS="--sandbox=art/motion --rig=husk --clip=attack --speed=0.25"
```

For a portable review folder use Linux with Godot from setup, xvfb-run, Mesa, FFmpeg with libx264 and Python with Pillow 11 or newer. Run from the repository root and give a new destination each time.

```sh
python3 tools/art/motion/motion.py player walk build/walk
python3 tools/art/motion/motion.py player vault build/vault
python3 tools/art/motion/test_measure.py
```

Open index.html locally. Each numbered cell has its own 45 pixel silhouette. Gold marks the expected strike. The two silent films replay the same samples. The large dot on each path is its start. The sandbox uses clip names directly. The report also resolves borrowed player actions from traversal and stealth.

[Player walk](../../tools/art/motion/examples/player.png) and [render fixture walk](../../tools/art/motion/examples/worker.png) are from Godot under the same lamp. The fixture is installed only in the [comparison checkout](art_frames.md). At the puppet's walk speed the inferred foot moves 45 cm during stance. The worker's planted foot moves 0 cm.

## Reading measures.json

- Travel and stance use distance per sample. Playback speed changes time and distance per second together. A rendered foot within 5 mm of its lowest point is grounded. The puppet lacks heights, so use backwards travel of its leg socket as an estimate. Slide is the greatest distance between planted positions in one stance, including across wrap. Missing observations are null.
- Loop excess compares the wrap with the largest internal step. Positions are in the ground plane. Strike error uses maximum forward hand reach against the authored strike, in seconds.
- Rate counts stored samples per natural second, capped by the authored frame rate. Puppets use their interpolated pose table. Films round to the nearest 60 Hz output tick.
- Every ordered pair is included, even if play never requests it. End cuts and worst interruptions compare sockets shared by both clips with the incoming first pose, before blending. A flag over 6 cm identifies a cut to inspect. Gameplay blending, movement between clips and weapon tips need separate review.
