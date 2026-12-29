# Companions

People to rescue, who then follow, wait, hide, and live and work in the hideout. Try it with `make run ARGS="--sandbox=companions"`. The console command `companion` lists everybody, and `companion companions.teo here` brings one.

## Who

| Person | Where | Wants | Good at |
| --- | --- | --- | --- |
| Teo Lasko, bus mechanic | Millrace, on the roof of the plaza | a bandage | `repair` |
| Imani Frost, nurse | Brennock, office wing of Saint Anselm Hospital | a first aid kit | `nurse` |
| Kit Alvarado, runner | Brennock, roof of the Courier print works | tinned food | `forage` |
| Anneke Thole, corporal | The Buffer, office of the quarantine pens | a suppressant | `watch` |
| Sunniva Dahl, crane operator | The Stacks, roof at the container port | a can of fuel | `watch` |
| Amos Rusk, hunter | Coldwater Valley, in the old chapel | water | `forage` |

A person is a definition in `content/companions/` (`npc`, `skill`, `found`), an NPC in `content/npcs/`, a conversation, a quest and three slides in `content/endings/companions.json`. `found` is a story place or a cell of a location. Nobody appears while their region is not part of the world.

A call on the radio begins each quest once the player knows the region. Walking up to somebody begins it as well.

## Parts

| Part | What it is |
| --- | --- |
| `CompanionSystem` | One per world. Knows everybody, takes orders, brings bodies in and out of play. Saved as the section `companions`. |
| `CompanionState` | What is remembered of one person |
| `CompanionBrain` | Child of the `Npc`. Moves the body. |
| `CompanionTrail` | The climbs, leaps and rides of the player, which followers repeat |
| `CompanionHousehold`, `CompanionChores` | Life in the hideout |
| `CompanionPanel` | Those who are out, at the left edge of the screen |

## Rules

- **Following:** they walk by themselves while there is a way. Otherwise they repeat the player's moves, one by one. Whoever is stuck or too far behind catches up out of sight. They come along into dens and other regions.
- **Waiting and hiding:** nobody waits for ever. After twelve hours they go home, if there is one.
- **Home** is the hideout where the player slept last. The way there takes time, and other regions take four hours.
- **The infected** leave a companion alone unless they are hunting or very close, so a companion never spoils the player's stealth. Whoever hides is only felt within arm's reach.
- **Down, not dead:** a hit that would kill brings them down for a minute. Helping them up takes two seconds. Without help they die for good.
- **When the player dies,** followers get them home.
- **Work:** `repair` mends boards during a siege, better with wood in the stash. `watch` calls out the side they come from and lowers Heat. `nurse` triples the healing of the others and makes bandages. `forage` brings supplies at dawn. Everybody can do everything, and is twice as good at their own skill.
- **Sieges:** everybody except the lookout and the mender hides in the corner furthest from the doors. When something gets in, all of them do.

## For escape routes

- **Saved by themselves:** when the `finale` quest of a route is completed, everybody who is with the player, and not down, counts as saved. The effects of the quest come after that, so a route that loses somebody says `{"do": "save_survivor", "npc": "...", "saved": false}` in `on_complete`. They then get their slide "left behind".
- **Gathering:** `{"do": "muster_companions", "place": "<story place>", "order": "wait"}` brings all of them to the last step, wherever they were. If the step fails, they go home.
- **Who is there:** conditions `companion` (`npc`, `state`), `companions` (`min`, `max`) and `companion_skill` (`skill`). Skills are the way to make a companion useful: `repair` for engines, `watch` for patrols, `nurse` for wounds, `forage` for ways through the wild.
- **What they do:** `companion_order` (`npc`, `order`) sends somebody to hide or follow in the middle of a step.
- **States** for `companion`: `stranded`, `with_us`, `follow`, `wait`, `hide`, `home`, `safe` (has reached a hideout once), `hurt`, `down`, `dead`, `left` (with us, but not saved).

```json
{"id": "winch", "type": "meet", "text_key": "route.river.winch",
 "when": [{"if": "companion_skill", "skill": "repair"}]}
```

## Limits

- They push the infected away, but do not fight or carry weapons.
- They have no quick order button. Orders are given in conversation.
