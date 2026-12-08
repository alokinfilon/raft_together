# Risks and debt

| Risk or debt | Owner | Guard | Review |
|---|---|---|---|
| Study notes are inside the project folder and could be committed or packed | Dev A | `.gitignore`, `.gdignore`, check the APK file list | every release; better, move them out |
| Core loop not fun: the playtest gate was skipped at Phase 6, not passed | both | run playtests on the grey-box raft; decision 0006 | before more content is built on it |
| No build runner yet, so nothing blocks a bad merge | Dev A | run `tools\ci\run-checks.ps1` by hand; `runner.md` | as soon as a host is chosen |
| Build variants are minimal: debug key, APK only | Dev A | completed in Phase 34 | Phase 34 |
| No remote repository, so the work exists on one laptop | Dev A | choose a host and push | now |
| Office firewall blocks large-file uploads to GitHub | Dev A | use another network when the first binary asset is added | first binary asset |
| Prebuilt export template fixes the API levels and cannot produce an app bundle | Dev A | switch to a Gradle build | Phase 34 |
| Godot installed under a downloads folder | Dev A | move to a permanent folder and update `GODOT_PATH` | soon |
| Boot stage for audio does nothing yet | Dev A | the order is fixed and logged | Phase 19 |
| Placeholder menu | Dev B | it is a routed screen | Phase 16 |
| Safe area, cut-outs and readability are unchecked on a phone (D-06, D-07) | Dev B | margins are tested as arithmetic only | before any more screens |
| Analytics types are minimal | Dev A | consent is denied by default, nothing is collected | Phase 29 |
| No crash reporter or consent screen, so **no build goes to anyone outside the team** | Owner | release owner checks before sharing | Phase 29 |
| The catalogue loads every level scene at boot | Dev A | content is reached through the provider | Phase 23 |
| **The Skeleton gate (Phase 13) was not done before Phase 14 started**: winning, saving, kill and interruption are unproven on a phone | both | tests and the kill test on the laptop only | before any more content |
| No art yet, so the image import rules have only met made-up inputs; audio and model rules do not exist | Dev B | decision 0014 | first art asset, Phase 19 |
| Drifting logs appear and vanish in open water with no splash | Dev B | place the spawner out of sight, or add effects | Phases 20, 23 |
| Retry memory growth and retry time are not measured on a phone | Dev A | G-08 counts nodes and listeners | before Phase 30 |
| The bot wins level 1 with two hits of three, so a first player may often lose | both | one data file | first playtest |
| Load, retry and home have not been timed or cycled on a phone | Dev A | load time is logged; leases and node counts are tested | before Phase 10 content, then Phase 30 |
| Pause and result panels are outside the router | Dev B | decision 0015 | Phase 17 |
| One frame cap of 30; the laptop's window does not always obey it | Dev A | the readout shows the measured rate; check on the phone | Phase 30 |
| Memory per frame and retry memory growth are not measured | Dev A | tests check node and subscriber counts only | Phase 30 |
| Temporary controls; fixed dead zone and curve | Dev B | decision 0005 | Phases 17, 18 |
| Control scheme and thrust type are defaults, not playtest results; the raft is built on them | both | the scheme is one scene to swap | first playtest |
| Pause button answers only the first finger | Dev B | replaced with the real HUD | Phase 17 |
| Boot deadlines are guesses | Dev A | durations are logged per stage | Phase 30 |
| 50 Hz, the speed cap and physics time are unmeasured on a phone | Dev A | order probe button; device checks | Phase 30 |
| Failure and refill rules are defaults nobody has played | both | one data file; decision 0007 | first playtest |
| A finger held through a respawn stops doing anything, and the steering knob can look turned | both | decision 0010; judge it on the phone | first playtest |
| Three hits, 10 energy a hit and 25 a bean are untested values | both | one data file and three definitions | Phase 25 |
| The checks take over two minutes, mostly the bot driving the levels | Dev A | move the bot to the runner when there is one | when a runner exists |
| No sound or effect on a hit or pickup; the swinging log passes through the raft | both | decision 0010 | Phases 19, 21, 23 |
| Energy limits average speed to about 3 m/s while thrust is held, which may feel slow | both | one data file; level length can follow | first playtest |
| A save is flushed but not fsynced, so a power cut during a write is unproven | Dev A | the backup copy; decision 0013 | Phase 31 |
| Android backup is off, so a new phone starts fresh | Owner | decision 0013 | Phase 31, with privacy review |
| Save time and suspend time are not measured on a phone | Dev A | both are logged | at the Skeleton gate |
| Placeholder run readout and result screen | Dev B | decision 0007 | Phase 17 |
| `PlaySceneAnchor` is minimal; levels are grey boxes | Dev A | tests check what each must contain | Phase 23 |
| Flat support: no drops, ramps or jumps; handling values untuned | Dev A | decision 0008, physics-settings.md | before Phase 23 |
| Follow camera has no collision, shake or settings | Dev B | decision 0006 | Phase 21 |
| Handling values are untuned first targets | both | one data file | first playtest |
| Draw calls and per-tick allocations with the raft are not measured | Dev A | none yet | Phase 30 |

## Skeleton gate stand-ins

The gate is judged with these. **Nothing listed as not yet proven may be claimed.**

| Needed at the gate | Stand-in used | Replaced or proven in |
|---|---|---|
| pause | `PlaceholderPausePanel` | Phase 17 |
| result | `PlaceholderResultPanel` | 17 |
| HUD and controls | `PlaceholderRunReadout`, `TempControls` | 17 |
| settings | no screen; only the store round trip is proven | 18 |
| audio | none; "no stuck audio" is **not** claimed | 19 |
| player text | English table, first wording | 33 |
| level select | one Play button | 16 |
| performance numbers | manual readings | 24, 30 |
| memory report, debug menu | none | 23, 32 |
| pause hold across real screens | not claimed | 17 |

## Rules the tests do not enforce (check in review)

The checks read source text line by line. They miss statements split over lines, references built from strings, and use of another layer through a value whose class is never named.

- Mutable data held in `const` collections or in objects reachable from a `const`.
- Randomness in rules that does not come from the run seed.
- No personal data, device identifiers or typed text in logs.
- Every `subscribe` is owned by a `SubscriptionBag` or disposed.
- Publishing a signal allocates nothing: designed for it, not measured.
- A failing signal handler is logged by the engine with its file and line, not by our log.
- Exceptions to a banned call really were reviewed by the person named.
