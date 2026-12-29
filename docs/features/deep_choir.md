# The Deep Choir

The boss of Coldwater Valley: eleven singers grown into one, at the bottom of the No. 6 mine (`den.coldwater.mine`). Try it with `make run ARGS="--sandbox=coldwater/den_mine"`.

## The fight

- **The song protects it.** While it sings, it takes `song_factor` of the damage, and everybody within `song_reach_m` who is not behind stone takes in Viral Load.
- **A mine horn breaks the song.** Each of three breakers feeds one shift horn a few steps away. A horn with power hums, and the hum draws the Deep Choir. Sound the horn while it is within `horn.reach_m`: it is dazed for `daze_s`, silent for `broken_s` and takes `broken_factor` of the damage. The horn trips its breaker, which can be thrown again later.
- **The crescendo.** From afar it draws breath and sends out a ring. Stone stops the ring, so stand behind a pillar. Nothing else helps.
- **Voices** tear loose from the den's growths each time its health passes a mark (`voice_calls` marks). A growth that was cut before the fight gives none.
- **It barely sees.** It follows what it hears. Standing still in the dark is a way to be forgotten.

Its death clears the den, see [dens.md](dens.md).

## Tuning

`content/enemies/deep_choir.json` and `content/tuning/deep_choir.json`. The scripted tactics in `tests/scenario/deep_choir/deep_choir_tactics.gd`, with the fire axe or the baseball bat and three bandages, won 11 of 12 runs in 130 to 230 seconds. A bot that only swings loses. No person has played it or heard it yet.

## How it works

`DeepChoirBehaviour` builds on `InfectedTypeBehaviour`. `MineHorn` is a den thing for the marker `mine_horn circuit=<name>`. `DeepChoirRing` is the crescendo, drawn unshaded so that it can be seen in the dark. `DeepChoirBar` is the display. The body is drawn in `tools/artgen/artgen/generators/rigs_coldwater.py`, the voice in `tools/sfxgen/sounds_coldwater.py`.

## Pitfalls

- Things farther than the streaming radius from the player do not exist yet, so the gallery must stay about as wide as it is.
- Without the hum the fight stalls: both sides wait for the other in the dark.
- There is no ending scene and no music of its own.
