# The Air route (D10)

A medevac helicopter stands at Tanner Field in Coldwater Valley. The player finds what it lacks, guards it for a night, and flies it over the Line. The code is in `game/escape/air/`, the route in `content/routes/air/`, and every number in `content/tuning/air.json`.

## The steps

The route is on the board once `main.air_lead` is set (the main story) or the pilot has been met (`air.met_pilot`).

| Need | Where | Done when |
|---|---|---|
| Know what it lacks | Look at the helicopter, Tanner Field | flag `air.looked` |
| Pilot | Lou Fenwick (`npc.air.pilot`) at the fire tower, Coldwater. Wants two suppressants | flag `air.pilot` |
| Rotor blade | The wreck on the tower roof, Brennock (`brennock.crash.rotor`) | `item.rotor_blade` packed |
| Instruments | The drone shed, The Buffer (`buffer.drone_shed.log`) | `item.avionics` packed |
| Fuel | Pump four cans at Tanner Field, then filter each with a cloth at a workbench | four `item.aviation_fuel` packed |
| Lights | Mend the generator at Tanner Field with two electronics | flag `air.lights` |

## The night

`quest.air.finale` goes through `arrive`, `fit`, `dusk`, `hold`, `board` and `fly`. `AirField`, a world system, runs `hold` and `fly`. The rules of the night are in `AirDefence`, which has no nodes.

- Lou works only while the floodlights burn and the player is within 45 metres.
- The generator trips three times. Starting it again takes 2.5 seconds.
- Waves come out of the dark, and tear at the helicopter. It can be patched for free, but that takes 4 seconds.
- The usual night attack does not happen, so the two never add up.
- Somebody in the group with the skill `repair` makes the work a quarter faster, and the helicopter a little tougher.
- If the helicopter is lost or the player dies, the route goes back to the board. The parts stay packed.

The lamps are plain light on purpose. Ultraviolet would keep all infected away and there would be no night to survive.

## The flight

`AirFlight` holds the rules, `AirFlightCourse` the layout, `AirFlightView` and `AirFlightHud` draw it, and `AirFlightLayer` reads the controls. The world is paused below it. The course is the same for a run, so a second try can use what the first one taught.

- Searchlights wander. In their light the helicopter is soon seen, and then they follow it. Smoke hides it.
- Drones only shoot at what they know about. A flare draws them for five seconds. Masts bring them down, and hurt the helicopter.
- Near the Line guns fire at where it will be. A ring shows the place.
- After a crash the player starts the flight again. In One Life a crash is death.

## Trying it

- Sandbox `escape/flight` plays the flight alone.
- Console: `air ready` packs everything, `air begin` also starts the last step, `air held` ends the night well, `air fly` takes off.

## Balance

A simulated pilot that looks two seconds ahead gets through on 20 of 20 courses in Story and Standard, and on 14 of 20 in Harsh. Flying straight on fails on all 20. A bot with a shotgun, 60 shells, a vest and a helmet played ten nights each with the numbers in use: it won 9 on Story, 7 on Standard and 4 on Harsh, where the aim is 9, 7 and 4. The shelf in the hangar always holds twelve shells. Before that it won about half on Standard and fewer than a third on Harsh. A player on day 35 has guns, armour, perks and company, so this should be hard but fair. No person has played either.

## For the endings (D16)

- The ending is `ending.air`. The quest sets `air.flown` and counts Lou as a survivor. Companions with the player are saved as on every route.
