# From this repository to Steam

Nothing has been uploaded, and there is no Steamworks account yet. Everything here was tried against a stand-in, except the steps marked "needs the account" and `build.sh`, which needs the real library.

**Still open:** the release of the library GodotSteam. Choose the GDExtension release for Godot 4.8 at [codeberg.org/godotsteam](https://codeberg.org/godotsteam/godotsteam/releases), its only home, and put its version, address and checksum at the top of `tools/release/steam/get_godotsteam.sh`. `build.sh` then compares the library with what the game calls.

## What only Olli can supply

1. **The title**, checked for trademarks. Only the shown name changes. Leave the folder of the saves (`custom_user_dir_name`) as it is, or existing saves are lost from view.
2. **A Steamworks account.** Valve asks for the legal name, a bank account in the same name and a tax form, and checks them for up to 30 days. Each game costs a fee of 100 US dollars.
3. **Three numbers** from Steamworks: the app, the depot for Windows and the depot for Linux. They go into `tools/release/steam/steam.json`. They are not secret.
4. **A Steam account for builds**, with the rights "Edit App Metadata" and "Publish App Changes To Steam". Its password and Steam Guard code are typed into `steamcmd` and never belong in the repository.
5. **The decisions and signatures** in [store_page.md](store_page.md) and [disclosure.md](disclosure.md).

After the fee is paid, a first game can come out after 21 days at the earliest. The "coming soon" page must be public for two weeks, and the reviews of page and build take one to five days each. Source: [Steamworks, onboarding](https://partner.steamgames.com/doc/gettingstarted/onboarding), read on 2026-12-30.

## Setting the game up at Steamworks (needs the account)

`tools/release/steam/kit.sh` writes `build/steam/kit`:

| File | Goes to |
| --- | --- |
| `achievements.md`, `badges/` | Stats & Achievements. Names and texts are typed in by hand, and each has two pictures. |
| `rich_presence_english.txt` | Community, Rich Presence localization |
| `cloud.md` | Steam Cloud. Saves, endings, past runs and achievements are shared between computers; settings are not. |

Also set:

- **Launch options:** `escape.exe` for Windows, `escape.x86_64` for Linux.
- **Depots:** one for each system, both in the package that testers and buyers get.
- **Steam Input:** the default template "Gamepad". The game needs no action file of its own.
- **A private branch** called `playtest`, with a password.

Publish these changes in Steamworks, or the game does not see them.

## Building and uploading

```bash
tools/release/steam/build.sh                       # build/steam/linux and build/steam/windows
tools/release/steam/upload.sh <account>            # a rehearsal: logs only, nothing is uploaded
tools/release/steam/upload.sh <account> --upload   # to the branch playtest
```

The build works without the numbers, but then never looks for Steam. The upload stops when a number is missing, when the build has changes that were not committed, and when the branch is the one that players get. A build becomes public only by hand, on the Steamworks page "Builds".

## First test with the real Steam (needs the account)

1. Install the game from the branch `playtest` and start it from Steam. `Help`, `Copy details of this computer` must say `Store: steam`.
2. Open the overlay in play: the game pauses.
3. Claim the firehouse: the achievement "A door that closes" appears.
4. Look at your own profile from another account: it shows the day and the region in words, not as `#presence_day`.
5. Save, quit, wait for the cloud, and continue on a second computer or a Steam Deck. Delete the run there: it is gone on both.
6. Pull the network cable and start the game: it runs as usual.
