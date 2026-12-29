# The Foreman

The boss of The Stacks, on the cracking floor under the refinery (`den.stacks.refinery`). Try him with `make run ARGS="--sandbox=stacks/refinery"`.

## The fight

- **His plate** lets a tenth of a blow through. Burning gas or the load of the crane cracks it for `cracked_s` seconds and dazes him, at most once every `daze_rest_s`. Then he can be hurt, and a blade works too. Current runs off the steel.
- **Every crack leaves a gap** that lets `plate_loss` more of each later blow through.
- **He keeps his floor in order.** When a gas valve is open he walks to it and strikes the wheel until it turns, which takes `valve_blows` blows. That is where the gas catches him. Afterwards he comes for whoever opened it.
- **The board by the door** has a switch for the torn cable at each gas line and one for the crane. It feeds two of the three. A cable that stays live burns the gas again and again, also under the player.
- **He slams the ground** around him when prey is near. A ring shows the reach.
- **Below half of his health** he hurries.
- **Leaving** heals him. His death clears the den.

The display shows his health, golden while he is cracked. After three blows on the plate it gives a hint.

## Tuning

`content/enemies/foreman.json`. The scripted tactics in `tests/scenario/foreman/foreman_tactics.gd`, with a fire axe, three bandages and a respirator, won 12 of 12 trial fights in 130 to 225 seconds and never lost health. A bot that only swings dies with him above half health. No person has played it yet.

## How it works

`ForemanBehaviour` builds on `InfectedTypeBehaviour`. The machines are those of [industrial.md](industrial.md), and `meta.industrial` of a hit tells him what cracked him. `ForemanRing` is the warning on the ground, `ForemanBar` the display. His voice is in `tools/sfxgen/sounds_foreman.py`. `ForemanRig` is his body (`content/rigs/foreman.json`): it holds the wrench and shows the torn plate while he is cracked. The slam reaches further than the wrench, so go by the ring.

## Known gaps

- There is no ending scene and no music of his own.
- How often he was cracked is not saved, but leaving the den heals him anyway.
