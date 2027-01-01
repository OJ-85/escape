# The infection in play

![Clean, Attuned, Kin, Turning and Lost. Last is Lost with infection effects at zero](../../tools/artrender/player/sight.jpg)

Read across each row. These are the same street at midnight with the display hidden. The meter selects the appearance on both rising and falling load. A pulse has two beats, speeds up gradually and disappears with reduced flashes. Veins start at the edge, with the longer branches arriving last. The setting for infection effects controls the veins, pallor, closing edges and glare. Night vision and changes to the body remain at zero effect strength.

| State | Visible on the player | View |
| --- | --- | --- |
| Clean | Ordinary work clothes | No extra screen pass |
| Attuned | Teal gloves with bright cuffs | Short, fine branches |
| Kin | Bare fingers with exposed bone | Forks, lighter shadows and some daylight glare |
| Turning | Longer fingers and a blue hood drawn over the helmet | Wider stems, further loss of colour |
| Lost | Bone breaks through the hood seam | A dark red border, pale roots and the strongest pallor |

## Hands and head

![Five stages at rest, swinging a crowbar and warming the hands](../../tools/artrender/player/infection.jpg)

ViralDress fits the same pieces to both forms of the player rig. The helmet socket carries the hood. The hand sockets leave tools in front. Their fingers keep the same shape when gripping different weapons. The stage changes as soon as the meter enters its range, while the tint follows the existing blend time. A player replacement or the removal of the screen clears the fittings. Nothing new goes in a save.

Rebuild the five lit pieces and inspect the three poses with the ART-04 environment and a display.

```sh
PYTHONPATH=tools/artgen:tools/artrender OPENBLAS_NUM_THREADS=1 \
    .tools/artrender/bin/python tools/artrender/player/infection.py
make import
.tools/godot/godot --rendering-method gl_compatibility --rendering-driver opengl3 \
    --fixed-fps 60 --resolution 1740x624 res://tools/artrender/player/infection.tscn
```

## Pulse

![Branch at rest, both beats and recovery](../../tools/artrender/player/pulse.jpg)

The clock integrates the current pulse rate, so a change of state after a long run cannot make the heart race through all the elapsed time. The outer branches grow to at most 21% of the screen height. They leave the middle open. At 1280 × 720, with the world paused, phases 0, .18, .32, .44 and .72 in Lost gave identical pixels in the central 880 × 320 rectangle. In the central 850 × 290, the standard deviation of luma in 8-bit levels was 19.6 in Clean and 22.1 in Lost. Mean colour spread per pixel fell from 3.31 to 1.94. The contrast check covers one scene. Human recognition time was not measured.

## Phantom

![Seven views 200 ms apart in the same patch of road](../../tools/artrender/player/phantom.jpg)

The figure falls behind its path by 15 cm and turns late, then catches up. The walking clip advances by distance throughout. Allowing a brief switch between the slow puppet and the faster frames changed the coat during the catch-up step. The phantom keeps the same collision-free root, sight check, fade and lifetime. It cannot strike, make a footstep noise or block the player.
