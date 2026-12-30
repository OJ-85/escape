# Story bible: calendar, names and voices

What every text in the game has to agree with. Read it before you write a line, and add to it when you invent a person or a date. `tools/validate/check_story.py` reads the tables of names and of delays below and compares them with the game.

## Calendar

People of the Authority count days of the outbreak. The player counts days of the run. **Day N of the run is day 40 + N of the outbreak.** Only the Authority, its papers and Wren say the high numbers, and Wren translates.

| Outbreak | Run | About | What happened |
| --- | --- | --- | --- |
| 1 | | July 27 | The first cases. PX-4 left the Ostrander building three days earlier. |
| 6 | | August 1 | The Line goes up. Loudspeakers. |
| 8 | | August 3 | Solvay refuses to sign. Lou Fenwick flies him out, and the helicopter comes down at Tanner Field. |
| 8 | | August 3 | Boone, Ortega and Pickett leave the Millrace depot to mend a feeder, and never sign back in. |
| 9 | | August 4 | The evacuation stops. Teague locks sixty people into the school gym. |
| 8 to 14 | | second week | The mail stops. The County stops counting Coldwater. |
| 23 | | | Robin Aldous, contractor, comes in through Checkpoint 9. |
| 27 | | | Wren begins to call on a band that nobody uses. |
| about 43 | 3 | | An Authority helicopter comes down on a tower in Brennock. |
| 41 | 1 | September 5 | The run starts. The player answers Wren. |
| 46 | 6 | September 10 | The bridge to Brennock opens. |
| **70** | **30** | **October 4, 21:00** | Operation Cauterize |
| up to 76 | 36 | October 10 | The latest it can be, with every delay |

So it is late summer and early fall in the game. Nothing in it can remember a winter, and nobody has been locked up for "ninety days". Things from before the outbreak may be as old as they like.

### Delays

| Action | What | Days |
| --- | --- | --- |
| `main.fuel` | drain the fuel train | 2 |
| `main.reading` | Solvay sends a false reading | 2 |
| `main.beacon` | switch off the beacon in the relay station | 2 |

Some modes allow fewer days in all, and with the open clock there is no date. So a text may promise "a couple of days" or "they need time", but never a new date.

## Names

A first name and a family name belong to one person, unless two people are related and it says so here. The dead and the people who are only mentioned count too. Samples and sandboxes do not.

| Name | Who | Where |
| --- | --- | --- |
| Ellis Wren | lieutenant, Signals. Always "they". | radio, Buffer |
| Marguerite Osei | leads the Holdouts, drove the 14 | Brennock |
| Emmett Sayre | notary, sells papers | Brennock |
| Josie Tran | rigger | Brennock |
| Del Novak | keeps the shelf | Brennock |
| Priya Raman | medical student | Brennock |
| Roy Sadler | bus mechanic (`npc.brennock.pike`) | Brennock |
| Bex Alvarado | runner, Kit's sister | Brennock |
| Kit Alvarado | runner, seventeen, Bex's younger sibling. "They". | companion, Brennock |
| Imani Frost | nurse, third floor of Saint Anselm | companion, Brennock |
| Sami | runner, killed at the Roost | mentioned |
| Dez | runner, killed at the Roost | mentioned |
| Bertram | hangs washing on the north roof | mentioned |
| Gwen | editor of the Courier | mentioned |
| Tobias Brandt | "Toll", leads the Ferrymen | Stacks |
| Magda Kowal | boat mechanic | Stacks |
| Carmen Ruiz | dispatch | Stacks |
| Odile Mercer | trader | Stacks |
| Old Tam | kept the harbor lights | Stacks |
| Emil Voss | owes Brandt | Stacks |
| Dell Harrow | the Foreman | Stacks |
| Hanne | lit the lamp for the man in the crane | mentioned |
| Sunniva Dahl | crane operator, counts | companion, Stacks |
| Ruth Lindqvist | mine surveyor | Coldwater |
| Mother Aurel | leads the Choir | Coldwater |
| Imre Solvay | doctor, made PX-4 | Coldwater |
| Sister Wick | keeps the Choir's stores | Coldwater |
| Brother Loam | the Choir's garden | Coldwater |
| Edda | names the dead | Coldwater |
| Tobin | the Listener | Coldwater |
| Amos Rusk | hunter | companion, Coldwater |
| Marit | the bride | mentioned |
| Jonah | the groom | mentioned |
| Lou Fenwick | pilot. "They". | Coldwater, Tanner Field |
| Deputy Director Strand | runs Calder for the Authority and signs the head count. "She". No first name. | radio, telephone |
| Dana Reyes | captain, north sector. Never "he" or "she". | Buffer |
| Corporal Hale | wants out | Buffer |
| Sergeant Sorrel | leads the deserters | Buffer |
| Pike | sapper | Buffer |
| Doyle | quartermaster | Buffer |
| Okafor | doctor of the field hospital | Buffer |
| Amsel | clerk, records | Buffer |
| Oren | the string man | Buffer |
| Anneke Thole | corporal | companion, Buffer |
| Sergeant Mott | Checkpoint 9 | Paper route |
| Corporal Ilves | Checkpoint 9 | Paper route |
| Lieutenant Drost | Checkpoint 9 | Paper route |
| Robin Aldous | contractor, dead. The player's name on the Paper route. | mentioned |
| Nell | contractor, bitten | Paper route |
| Eli | Nell's son | mentioned |
| Ines Calloway | carries letters | Millrace |
| Walter Dunn | radio repair | Millrace |
| Noor Haddad | nurse | Millrace |
| Lyle Marsh | school custodian | Millrace |
| Teague | evacuation marshal, dead in the gym | mentioned |
| Ada Pruitt | parish food bank | Millrace |
| Adeyemi | teacher of Room 12 | mentioned |
| Orsini | railway man | mentioned |
| Rosalie | waits behind Locker 31 | Millrace |
| Dev | whom Rosalie waits for, dead | mentioned |
| Quist | gets the insulin at the station | Millrace |
| Garrick Bell | brother of Lorne | Millrace |
| Lorne Bell | brother of Garrick | Millrace |
| Teo Lasko | bus mechanic, drove the 17 | companion, Millrace |
| Osk Lindgren | lineman | Stacks |
| Abbott | dispatched buses | encounter |
| Hollis | lineman of Crew Four | encounter |
| Private Lowe | deserter | encounter |
| Boone | Crew Two, the player's crew. On the duty board, and one of the three names at the end. | mentioned |
| Ortega | Crew Two, as above | mentioned |
| Pickett | Crew Two, as above | mentioned |
| Abelard | played chess by pigeon | mentioned |

Families: Alvarado, Bell.

## Rules for all text

- American English: gray, neighbor, flashlight, truck, apartment, "Mom".
- Contractions by default. Only Strand, Solvay, Aurel, Amsel at his desk and the Authority on the air leave them out, and it should be heard as a choice.
- Do not reach for eleven or forty. When a number is needed, pick one that nobody else has said. Nineteen belongs to the people at Saint Brendan's, two hundred and six to Osei, four thousand three hundred and six to the head count.
- Do not end every speech on a neat reversal ("It is not X. It is Y."). One in a conversation is plenty. Let people stop in the middle, answer a different question, or say something practical.
- No line is longer than two lines on the screen, and no answer longer than one.
- If two answers lead to the same reply, the reply has to fit both. Otherwise write two.

## Voice sheets

One row to hear each person by. "Says" is a line in the right voice, not a quote from the game.

### On the radio, and the Authority

| Who | How they talk | Says |
| --- | --- | --- |
| Wren | Radio procedure when nervous, dry when safe. Corrects themselves out loud. Notices weather and tea. Never says "trust me". | "Copy. Sorry. I mean yes." |
| Strand | Courteous, complete sentences, no contractions. Thanks people. Never threatens, never raises her voice, and remembers birthdays. | "I am so sorry to ring at this hour. Is it still raining where you are?" |
| Hale | Young, talks in circles until he gets to the thing. "I guess." Avoids the word "shoot". | "It's a good ditch. I guess. As ditches go." |
| Reyes | Clipped orders with the subject left out. Asks no questions to which the answer would have to be written down. | "Gate's yours. Four minutes. Go." |
| Amsel | Files everything, himself included. Lists. Apologizes to paper. | "That would be form nineteen. We are out of form nineteen." |
| Sorrel | Low, unhurried, uses first names. Swears mildly. | "Sit down, for God's sake, you're making the kid nervous." |
| Pike | Jokes about losing fingers. Explains with his hands, so half the nouns are missing. | "This one goes in that one. Not hard. Hard's bad." |
| Doyle | Salesman's cheer. Everything is a "unit". | "Two units of soup, friend, barely dented." |
| Okafor | Finishes the examination before the sentence. | "Breathe in. You were saying. And out." |
| Mott | Bored. Has said each sentence a thousand times and drops the ends. | "Name, firm, day you came in. Any order." |
| The bulletin | Passive, no contractions, never a person in it. | "Residents are reminded that the closure is precautionary." |

### Millrace

| Who | How they talk | Says |
| --- | --- | --- |
| Calloway | Fast, wry, thinks in routes and stairs. | "Left at the bakery, up the fire escape, don't look at the bakery." |
| Dunn | Half deaf. Answers what he thought you said. Loves equipment more than people and knows it. | "Say what? No, that's the good solder." |
| Haddad | Tired nurse. Orders phrased as questions. | "You're going to drink that, aren't you?" |
| Marsh | Polite, formal with the building. Calls doors by number. | "Door six sticks in the heat. You lift and then you push." |
| Pruitt | Church lady with a ledger. Never runs out of small jobs. | "Since you're standing there, hold this." |
| Teo | Easygoing. Compares everything to buses. Starts sentences with "See". | "See, that's a clutch noise. People make it too." |

### Brennock

| Who | How they talk | Says |
| --- | --- | --- |
| Osei | Bus driver: timetable words, short, fair. Counts under everything she says. | "We leave when we're all on. That's the whole system." |
| Sayre | Smooth and a little old-fashioned. Compliments as sales. Never answers a yes-or-no question with yes or no. | "What a very good question. May I see your hands?" |
| Tran | Theater slang. Checks your knots while she talks. | "House lights at nine. Then it's their show." |
| Novak | Inventory. Shy about kindness, and hides it in the numbers. | "One tin extra. Counting error. Take it." |
| Raman | Student: quotes the textbook, then what really happens. | "The book says rest. The book had beds." |
| Sadler | Grumbles to machines and overhears people. | "Come on, sweetheart. Not you." |
| Bex | Coach. Verbs first. | "Knees. Bend them. Again." |
| Kit | Teenager. One word where two would do, then too many at once. | "Fine. It was fine. Okay, it was so high." |
| Imani | Soft and very exact. Tells people what she's about to do. | "I'm going to touch your wrist now." |

### The Stacks

| Who | How they talk | Says |
| --- | --- | --- |
| Brandt | Generous host with a knife in it. Speaks of himself as the river. Prices. | "Eat something. That one's free." |
| Kowal | From under a hull. Tools first, then people. Half sentences. | "Seven-eighths. Seven. That's, yes. Hi." |
| Ruiz | Dispatcher. Counts out loud, interrupts herself. | "Two in, one out, who's got the, never mind. What?" |
| Mercer | Customs officer still. Declares things. | "Anything to declare? You'd be surprised what people say." |
| Tam | Long sentences that wander to the harbor and come back. | "There was a Greek boat, and I'm getting to your question." |
| Voss | Flinches in the middle of words. Too many thank-yous. | "Thanks. No, thanks, really. Is that door shut?" |
| Dahl | Slow, exact, Nordic plain. Reports. | "Wind from the north. Three walkers. One is limping." |

### Coldwater

| Who | How they talk | Says |
| --- | --- | --- |
| Lindqvist | Dry old lady. The mine is "she". Offers food in place of feelings. | "She'll drop a roof on you, but she won't lie to you. Plum?" |
| Aurel | Hospice calm. No contractions, no hurry, no threats. Asks what you feel. | "You are holding your shoulders very high. You may put them down." |
| Solvay | Precise, European, no contractions. Says "one" when he means "I". | "One tells oneself that somebody else will read it." |
| Wick | Host of a retreat. "We" for everything. | "We don't lock it. We just close it." |
| Loam | Former preacher, now short of words. Talks about beans when asked about God. | "They come up or they don't. I water them." |
| Edda | Angry, young, spells names aloud. | "H-A-R-K. Then it's rubbed out. Who rubs out a name?" |
| Tobin | Hears first. Describes everything by pitch. | "Your left boot's flat. Half a tone." |
| Lou | Pilot's calm with bad jokes. Checklists. | "Fuel, no. Blade, no. Pilot, sort of." |
| Rusk | Slow country talk, long pauses, no self-pity. | "Wind'll turn. Give it a minute. There." |
| Thole | Regulations as armor. Confesses in the form of a report. | "Subject was cold. I closed the door. That's all of it." |
