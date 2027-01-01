# Drafts for the content survey

Whoever signs the survey answers for it, so read both drafts and correct them first. Source: [Steamworks, content survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), read on 2026-12-29.

## Generated content

Steam asks about generated content that ships with the game or its marketing and that players see or hear. It separates content made during development from content made while the game runs. Tools that only help with the work, such as code, are not what it asks about.

### Made during development

**Yes.** Draft public wording for the store page

> Escape uses artwork created with OpenAI image generation, including scenery, portraits, inventory icons and menu illustrations. Other pictures and animations were made with AI-assisted drawing programs and scripted models rendered in Blender. We used generative AI to write the story, dialogue, interface and store copy, and to write the programs that synthesize the music and sound effects. We selected and checked these assets during development. The game uses open-licence fonts.

### Made while the game runs

**No.** The game contains no AI model and does not connect to one. Ordinary game rules and a random seed determine the layout, loot and events of each run.

### Basis for the draft

The first-act review on 2027-01-01 covers the demo and the work included in the full game so far. The earlier account of Claude's work predates the image generation and rendering work with Codex.

| Part | How it was made | Where to check |
| --- | --- | --- |
| Scenery, icons, portraits, effects and screen pictures | OpenAI image generation in Codex, with reference sheets, selection, cropping, palette adjustment and generated lighting maps where used | `docs/art/reference/`, `tools/artpaint/recipes/`, `assets/generated/painted/` |
| Bodies, moving objects and clothing | Scripted models and animation, Blender renders and jointed sprites. Some icons and held items also use the Blender fallback documented in the recipes. | `tools/artrender/`, `tools/artpaint/recipes/`, `content/rigs/`, `assets/generated/rendered/` |
| Other artwork and visual effects | Drawing programs and game shaders written with AI assistance | `tools/artgen/`, `assets/generated/sprites/`, `game/art/` |
| Sound and music | Synthesized by programs written with AI assistance | `tools/sfxgen/`, `assets/generated/audio/` |
| Story, dialogue, interface and store copy | Written with generative AI | `content/text/`, `docs/store/` |
| Store pictures and trailer | Game captures can contain the generated material listed above | `tools/release/demo/` |
| Fonts | Barlow, Barlow Condensed and Patrick Hand, by their credited human authors under open licences | `assets/licensed/`, `assets/ledger/` |

Before submitting the survey, check the actual build and marketing files against this list and revise the wording for any later additions.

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
