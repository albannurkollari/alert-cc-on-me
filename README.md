<p align="center"><img src="docs/images/banner.png" alt="Alert CC On Me" width="800"></p>

# Alert CC On Me

> [!CAUTION]
> **On hold since WoW 12.1.7: alerts no longer show in arena.**
>
> Patch 12.1.7 stopped letting addons ask the game whether a hidden enemy spell is crowd control. In arena every enemy spell is hidden, and that check is how the alert, sound and voice decided to fire. So in arena they now stay silent, as they do anywhere else the game hides enemy spells. Where the game shows the spell, such as most of the open world, the addon still works.
>
> Blizzard is being asked to restore the check. This notice will be updated with the outcome.

A World of Warcraft Retail addon (Midnight, 12.1) that warns you **while** an enemy is casting crowd control at you (Polymorph, Cyclone, Fear, Hex, Mind Control, Sleep Walk and more), so you still have time to interrupt, stun, or break line of sight before it lands.

## Features

- **On-screen alert:** "Polymorph on YOU!" appears only when the cast is crowd control *and* aimed at you (not in arena since 12.1.7, see above).
- **Alert sound:** pick one of the game's own sounds (raid warning, war horns, drums, gongs, bells, alarms...). The addon ships no audio, so it stays tiny.
- **Voice callout (opt-in):** "Polymorph on you", spoken by a text-to-speech voice installed on your computer.
- **Spell list by class:** each CC spell sits under its caster's class with the class icon and color. Turn spells on or off, remove them, or add your own (`/accm add 12345 monk`).
- **Choose where it runs:** open world, arena, battleground and dungeon each have their own on/off setting.
- **Movable and scalable:** `/accm move`, then Shift+drag to move, Shift+mouse wheel to scale, right-click to lock.
- **Lightweight:** it only reacts to enemy cast events, runs no per-frame handlers, and never touches the network.

## Screenshots

| The alert | Options | Spell list |
|---|---|---|
| ![Polymorph on YOU! above the player](docs/images/screenshots/alert.png) | ![Options page with Where to alert and Visual alert](docs/images/screenshots/settings.png) | ![Spell list grouped by class](docs/images/screenshots/spell-list.png) |

## How it works

Since Midnight, the game hands addons enemy cast data as *secret values*. An addon may pass them to some UI functions but cannot read or compare them. The alert is built from nested frames whose transparency comes straight from two secret answers ("is it crowd control?" and "is it aimed at me?"), so it shows only when both are true. The addon itself never learns either answer. Since 12.1.7 the game refuses the first question for hidden spells, so in arena there is no answer to show the alert from.

Sound can't be decided from a secret value, so by default the sound plays only when the game leaves the spell readable:

| | Open world | Arena / restricted content |
|---|---|---|
| On-screen alert | yes | no since 12.1.7 (yes in 12.1.5) |
| Sound when crowd control is cast at you | yes | only for spells the game keeps readable |
| Sound on any enemy cast (opt-in sound mode) | yes | yes |
| Voice callout (opt-in) | yes | no since 12.1.7 (yes in 12.1.5) |

In 12.1.5 the voice got around this: the game's text-to-speech accepts secret text, so the addon builds the callout with a volume tag made from the two secret answers. The game speaks it at full volume when both are true and at zero otherwise, and the addon never learns which.

`/accm probe` (run it in a Skirmish) lists which CC spells stay readable in arena.

## Install

Copy the `AlertCCOnMe` folder into `World of Warcraft\_retail_\Interface\AddOns\`, then `/reload`. Keep enemy nameplates turned on: they're how the addon sees nearby enemies.

## Commands

| Command | Action |
|---|---|
| `/accm` | Open settings |
| `/accm test` | Preview the alert and sound |
| `/accm move` / `lock` | Move and scale the alert / lock it |
| `/accm spells` | Open the spell list |
| `/accm add <id> [class]` / `remove <id>` | Add (e.g. `add 198898 monk`) or remove a spell |
| `/accm list` | Print the spell list, flagging IDs whose game name doesn't match |
| `/accm probe [id]` | Show what the game lets the addon read |
| `/accm debug` | Print one line per enemy cast |
| `/accm perf` | CPU (client profiler), memory, active alert frames |
| `/accm on` / `off` / `status` | Enable, disable, show state |

## Development

| Path | Purpose |
|---|---|
| `tests/run.sh` | luacheck + [busted](https://lunarmodules.github.io/busted/) under Lua 5.1, the addon loaded against a WoW API mock that raises on any misuse of secret values. Uses local `busted`/`luacheck` if installed, otherwise Docker (`tests/Dockerfile`). `tests/run.sh bench` runs the micro-benchmark |
| `install.sh` | Runs the tests, then copies the addon into your AddOns folder (`WOW_ADDONS` overrides the path) |

## Releasing

`beta` is the default branch and takes every PR. `main` holds stable releases. Shipping follows DBM, BigWigs, Details!, WeakAuras and Plater: every change goes out as an untagged **alpha** build, and tags mark **releases** only. Both are built by the [BigWigs packager](https://github.com/BigWigsMods/packager), with no manual tagging.

| Merge into | Publishes | Where | Approval |
|---|---|---|---|
| `beta` (any change to the addon) | alpha build, versioned from git, e.g. `v1.0.0-3-gabc1234` | Alpha channel on CurseForge and Wago | none |
| `main` (the promotion PR from `beta`, merge commit) | tag `vX.Y.Z` | CurseForge, Wago, WoWInterface and GitHub Releases | required in the `stable` environment |

The stable version comes from the [Conventional Commits](https://www.conventionalcommits.org/) since the last release (`feat` → minor, `fix`/`perf` → patch, `!` → major), starting at `v1.0.0` for the first release. A promotion that holds only `docs`, `chore` or `test` commits publishes nothing. After each merge into `beta`, a single `beta` → `main` promotion PR is opened or refreshed. It lists the commits waiting for a stable release and the version merging it will publish.

Every PR is checked for commit format, luacheck, the busted suite and a package build, which is attached to the run so you can try it in game. Upload tokens (`CF_API_TOKEN`, `WAGO_API_TOKEN`) live in the `beta` environment for alphas and in `stable` with `WOWI_API_TOKEN`. A weekly workflow keeps the `.toc` `## Interface:` line on Blizzard's current live and PTR builds and opens a `fix(toc)` PR when they change.

Each market has a config in [`markets/`](markets): its channels, the `.toc` line holding its project ID, its token and its listing rules, which every PR checks (for example CurseForge's 400×400 avatar). Each market publishes from its own job, so a failed upload is retried alone. A merged PR labelled `CurseForge`, `Wago` or `WoWInterface` publishes to those markets only, one label or several; with no market label it goes to all of them. Stable releases always get a GitHub Release. A market is skipped until its project ID is in the `.toc`.

## How to contribute

Bug reports, spell-list fixes and code are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how to set up the repo, run the addon locally and run the tests. Please follow the [Code of Conduct](CODE_OF_CONDUCT.md), which includes Blizzard's rules for add-ons.

## License

[MIT](LICENSE) © 2026 Alban Nurkollari. See [`AlertCCOnMe/NOTICE`](AlertCCOnMe/NOTICE) for attributions.

---

*Disclaimer: this addon was developed with the aid of agentic coding.*
