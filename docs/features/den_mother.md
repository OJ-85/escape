# The Den Mother

The first boss, in the gym of Millrace Middle School (`den.millrace.school`). Try her with `make run ARGS="--sandbox=dens/school"`.

## The fight

- **She barely sees.** She goes after what she hears, also in the dark. She sleeps until there is a noise or light in her den.
- **The dark protects her.** In the dark she takes `dark_factor` of the damage, and a torch does not help. In the light of the den's lamps she takes `lit_factor`, and a blade cuts her as well as a club hurts her.
- **Three breakers** each light a third of the gym. The light dazes her for `daze_s` seconds, at most once every `daze_rest_s`. After that she walks to the breaker that feeds it and smashes it, and only stops for prey within reach.
- **She charges** in a straight line at prey that is far away. Step aside. A charge into a wall is loud, and throws her back `rebound_m`, or she would stay wedged beside the furniture.
- **Her brood** comes out of the den's growths each time she loses a quarter of her health, one from each, `brood_limit` at most. A growth that was cut for bloom before the fight gives none.
- **The last third is dark.** She tears out the wiring, so no breaker works any more. Only a charge into a wall opens her: she is dazed and soft for `split_s` seconds. Stay with a wall behind, let her hear you, and step aside late, because she turns with her prey until `special_aim_fixed_s` before she runs.
- **Leaving** the gym heals her. Her death kills whatever is left and clears the den.

The display shows her health, golden while she is soft. After three blows in the dark it says what is wrong.

## Tuning

`content/enemies/den_mother.json`. The scripted tactics in `tests/scenario/den_mother/den_mother_tactics.gd`, with the fire axe, three bandages and a respirator, won 20 of 20 runs in 64 to 112 seconds, of which the last third took 18 to 55, with two to four charges into a wall. A bot that only blocks and swings dies with her above half health. No person has played it yet.

## How it works

`DenMotherBehaviour` builds on `InfectedTypeBehaviour`. What is light comes from `DenSystem.lit_by()`, the breaker from `DenBreaker.of_circuit()`, and the end of the den from `boss` in its definition, see [dens.md](dens.md). `DenMotherBar` is the display. Her body is drawn in `tools/artgen/artgen/generators/rigs_den_mother.py`, her voice in `tools/sfxgen/sounds_dens.py`.

## Known gaps and pitfalls

- There is no ending scene. She just falls, and the den goes quiet.
- There is no music of her own.
- She does not fit behind furniture with a gap of one cell. Keep blocks against the wall, or the player is safe there.
- A breaker in a corner is a trap, because she comes for it. Leave open floor on both sides.
