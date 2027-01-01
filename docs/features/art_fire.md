# Fire and exposure on the ground

![Six hazards over a second and a half in Godot](../../tools/artpaint/hazards.jpg)

Petrol, red flare, ultraviolet flare, gas, acid and pipe bomb. Each row is another instant at 60 physics ticks per second (0, 8, 18, 35, 59, 90). Watch the gas rise to the short wall and curl past its bottom end. The clear wedge behind it is safe.

## Adding an effect

Attach a HazardPatch to a stationary zone at its centre on the correct level. Give it the gameplay radius in metres. InfectedHazard supplies the growing reach on every physics tick. For a throwable with flames, the UV type gives violet light, the small fire gives a red flare and the large fire gives a spreading petrol flame. Heat marks the entire footprint immediately, even while the tongues of fire spread. The zone keeps its existing light, scorch effect, damage and expiry. WeaponBlast adds a short flash for instant fire explosions with a radius in the damage data, including mines and charges. Ordinary damage ticks leave the original fire running.

A single fan covers the visible ground. It samples 96 directions against solid bodies on this level and checks again every tenth of a second for moving doors. It reuses the mesh while the outline stays put. The shader mixes two layers of painted smoke, a moving front and one of six surface treatments. It takes its age from physics and respects reduced flashes. The thin wisps above the ground can drift past the hot edge. The new acid glob points along its flight. A successful acid hit gives off a second short jet of vapour at the target.

The rim shows where a hurtbox can first overlap the circle. An actor's centre may still be outside. Clipping approximates the same line of sight as damage, with 3.75 degrees between samples and up to a tenth of a second of lag on a moving obstacle. Gas stays clear of places protected by corners. No changes to damage, exposure intervals, equipment wear, sounds or AI.

## Three petrol bombs

![Old particles above and new fires below](../../tools/artpaint/three_fires.jpg)

Godot 4.8 compatibility renderer on Mesa llvmpipe in Xvfb. A WorldRoot over parking tiles, three simultaneous 2.2 m petrol zones with lights and scorch marks spaced 174 pixels apart. Same scene with the previous WeaponZone, then with no fires. Vsync off, fixed 60 Hz simulation, 25 warmup frames and 240 wall-clock intervals between completed draws. Times in milliseconds.

| View | Fires | Mean fps | Median | 95th percentile |
| --- | --- | ---: | ---: | ---: |
| 640 × 360 | none | 177.1 | 4.97 | 9.58 |
| 640 × 360 | previous | 67.7 | 13.47 | 21.87 |
| 640 × 360 | new | 75.6 | 12.09 | 19.33 |
| 1920 × 1080 | none | 26.6 | 34.76 | 51.46 |
| 1920 × 1080 | previous | 19.3 | 51.72 | 69.23 |
| 1920 × 1080 | new | 19.6 | 51.18 | 63.53 |

Three fires averaged over 60 fps at the smaller size with some late frames. The software renderer missed 60 fps at full size even with the floor alone. Sustained 60 fps at 1080p on a gaming GPU remains unverified.
