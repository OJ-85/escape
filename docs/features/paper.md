# The Paper route

Walking out through Checkpoint 9 in somebody else's name. Try the ground with `make run ARGS="--sandbox=escape/paper"` and `disguise on` in the console.

## The steps

They start when the player makes the route the plan, and are data: `content/quests/paper/chain.json` and `content/dialogue/paper/chain.json`.

| Quest `quest.paper.` | Where | What | Gives |
| --- | --- | --- | --- |
| `price` | Emmett Sayre, Brennock terminal | 2 tape, 2 electronics | a blank sheet, and starts the next three |
| `uniform` | workshop of the motor pool, Buffer | take it | the uniform |
| `stamp` | office of Checkpoint 9 | 4 seconds at the desk, best in uniform | the stamped sheet |
| `name` | Amsel, field hospital | ask for a name in the register | the transfer order |
| `blood` | Dr. Okafor, field hospital | own blood below a Viral Load of 20, otherwise 1 suppressant | a vial. Not needed below 20. Can be repeated after 12 hours. |
| `finale` | Checkpoint 9 | see below | the way out |

- **A lost uniform:** Doyle in the culvert camp has another for 2 cloth.
- **A crew:** Sayre writes companions into the sheet for 3 tape (flag `paper.crew`). Without that they are left behind.
- **The uniform has to be taken off** to pack it at the board.

## The disguise

`PaperDisguise` is a world system. It works wherever the player wears an item with the tag `disguise` on the body, not only on this route.

- **While it holds,** people and machines of the Containment Authority do not take the player for an enemy. Everybody else does what they always do.
- **Suspicion** rises while somebody of the Authority sees the player do something odd, faster the better they see it. Faults add up. Without one it falls again.
- **The panel** at the top of the screen shows it, and names the worst fault.
- **Blown:** at full suspicion, after a blow or shot that they notice, or when the uniform goes on in front of somebody who is hunting the player. Those near by attack. It holds again once nobody has hunted the player for a while.
- **At peace** with the Authority, witnesses still turn on a false contractor, but forgive when it is over.

| Fault | What the player does |
| --- | --- |
| `weapon` | holds a weapon or something to throw |
| `sprint`, `sneak` | runs or crouches. Jogging is fine. |
| `trespass` | is in a place with the tag `military`, unless a permit covers it |
| `close` | crowds somebody |
| `veins` | has a Viral Load of 50 or more, near somebody |
| `face`, `line` | only a judge can tell, see below |

`PaperConduct` holds these rules and knows nothing of the world. A set piece adds what only it knows:

```gdscript
var disguise: PaperDisguise = PaperDisguise.current(get_tree())
disguise.permits.append(func(at: Vector2) -> bool: return road.has_point(at))
disguise.judges.append(_judge)    # called with (conduct, player), may add faults
disguise.add(0.35)                # a wrong answer
```

## The last step

`PaperCheckpoint`, a world system, runs while `quest.paper.finale` does and the player is near Checkpoint 9. The stages and conversations are data: `content/quests/paper/finale.json` and `content/dialogue/paper/checkpoint.json`.

| Stage | The player |
| --- | --- |
| `dress` | puts on the uniform |
| `gate` | answers Sergeant Mott, by day. The answers are in the description of the transfer order. Each wrong one costs 0.35 suspicion. |
| `line` | stands at the end of the line until called. Leaving it is a fault. |
| `blood` | takes the test with Corporal Ilves |
| `out` | walks to the inner gate |

- **The shift:** the people of this step exist only while it runs. Sleeping infected in the place are gone, and troops who were provoked before are calm.
- **Lieutenant Drost** walks up and down behind the line and knew the real Aldous. Within 5.5 metres the player has to face away. With the flag `main.reyes_looks_away`, Drost is not there.
- **Nell** stands ahead of the player and is infected. With a vial of clean blood she passes, without one she is held.
- **Where a contractor may be** depends on the stage: `zones` in the tuning, in cells of the location as x, y, width, height.
- **Failing:** the disguise is blown or the player dies. The uniform and order are taken away, and still count as packed at the board.
- **Companions** wait at home and are left behind, unless the flag `paper.crew` is set. Then they stand at the inner gate already.

## The blood test

`PaperBlood.judge` decides, and the board asks the same rule whether the route is ready.

| Viral Load | Own arm | Vial | Vial while suspicion is 0.6 or more |
| --- | --- | --- | --- |
| below 20 | passes | passes | fails |
| 20 to 74 | fails | passes | fails |
| 75 and more | fails | fails | fails |

## Words for quests and conversations

| Word | Meaning |
| --- | --- |
| condition `disguised` | the disguise holds |
| condition `paper_blood` with `give` | the test would be passed with the `arm`, the `sample`, or the `best` that the player has |
| condition `paper_suspected` | somebody watches the player's hands |
| effect `paper_suspicion` with `amount` | raises or lowers suspicion |
| effect `paper_caught` | blows the disguise |
| effect `paper_kit` with `taken` | gives the packed gear for the last step, or takes it away |
| effect `paper_leave_behind` | companions without a place on the sheet do not count as saved |

## Flags for the endings

| Flag | Set when |
| --- | --- |
| `paper.gave_sample` | the player gave Nell the vial, and she got out |
| `paper.nell_held` | she failed the test |
| `paper.crew` | the sheet names a crew, so companions get out too |

## Tuning and debug

`content/tuning/paper.json`: `watch` (attention and how fast suspicion falls), `conduct` (suspicion a second for each fault), `blown`, `close_m`, `veins`, `blood`, and for the last step `shift`, `line`, `drost`, `cells` and `zones`.

`disguise [on|off|blow]` puts the uniform on or off, and shows the suspicion. `paper` starts the last step with everything packed.
