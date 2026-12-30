# Drafts for the content survey

Whoever signs the survey answers for it, so read both drafts and correct them first. Source: [Steamworks, content survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), read on 2026-12-29.

## Generated content

Steam asks about generated content that ships with the game or its marketing and that players see or hear. It separates content made during development from content made while the game runs. Tools that only help with the work, such as code, are not what it asks about.

**Made during development: yes.** Draft for the public text on the page:

> The pictures, sounds, music and texts of this game were created with the help of generative AI. An AI model (Claude, by Anthropic) wrote the story, the dialogue and the store texts, and wrote the programs that draw the art and synthesize the sounds and music. No artwork, music or sound was made by a human artist. The trailer and store pictures are recordings of the game. [Name] directed the work and decided what is in the game.

**Made while the game runs: no.** The game contains no AI model and does not connect to one. Towns, loot and nights are dealt by ordinary rules and a random seed.

Olli decided on 2026-12-30 that all art and sound stays generated. What the statement rests on, as of that day:

| Part | How it was made | Where |
| --- | --- | --- |
| Art | drawn by programs that an AI model wrote; no image model was used | `tools/artgen/`, `assets/generated/sprites/` |
| Sound and music | synthesised by programs that an AI model wrote; no recordings, no audio model | `tools/sfxgen/`, `assets/generated/audio/` |
| Story, dialogue, interface | written by an AI model | `content/text/` |
| Store texts, trailer, capsules | written by an AI model; pictures from the game | `docs/store/`, `tools/release/demo/` |
| Fonts | made by people, open licence | `assets/licensed/`, `assets/ledger/` |

The fonts are the only part made by people. Change the text if that ever changes.

## Mature content

> This game contains frequent violence against infected people, and some against living people, with blood. It shows corpses, infection and bodily change, and themes of death, abandonment and mass killing by a government. It is seen from above, in a drawn style.

| Topic | In the game |
| --- | --- |
| Violence | frequent: melee weapons, guns, fire, explosives |
| Blood | yes, drawn, from above |
| Sexual content, nudity | none |
| Drugs, alcohol | medicine and painkillers; look through the item list again before signing |
| Gambling, purchases in the game | none |
| Strong language | read the dialogue again before signing |
| Flashing light | lightning, muzzle flashes and flickering lamps; there is a setting to reduce flashes |
| Suicide, self-harm | not a theme that anybody planned; read the dialogue again before signing |

The rating target in the plan is PEGI 18 and ESRB M.
