# Risks and debt

| Risk or debt | Owner | Guard | Review |
|---|---|---|---|
| Study notes are inside the project folder and could be committed or packed | Dev A | `.gitignore`, `.gdignore`, check the APK file list | every release; better, move them out |
| Core loop not fun: the playtest gate was skipped at Phase 6, not passed | both | run playtests on the grey-box raft; decision 0006 | before Phase 7 rules are tuned |
| No build runner yet, so nothing blocks a bad merge | Dev A | run `tools\ci\run-checks.ps1` by hand; `runner.md` | as soon as a host is chosen |
| Build variants are minimal: debug key, APK only | Dev A | completed in Phase 34 | Phase 34 |
| No remote repository, so the work exists on one laptop | Dev A | choose a host and push | now |
| Office firewall blocks large-file uploads to GitHub | Dev A | use another network when the first binary asset is added | first binary asset |
| Prebuilt export template fixes the API levels and cannot produce an app bundle | Dev A | switch to a Gradle build | Phase 34 |
| Godot installed under a downloads folder | Dev A | move to a permanent folder and update `GODOT_PATH` | soon |
| Boot stages for platform, settings, profile, audio, catalogue and input do nothing yet | Dev A | the order is fixed and logged | Phases 4, 5, 9, 13, 19 |
| Placeholder menu, and screen text shows raw keys | Dev B | decision 0003 | Phase 15 |
| Consent is held in memory only; analytics types are minimal | Dev A | denied by default, nothing is collected | Phases 13, 29 |
| No crash reporter or consent screen, so **no build goes to anyone outside the team** | Owner | release owner checks before sharing | Phase 29 |
| `PlaceholderCountdown` stands in for the referee | Dev A | tick counted, tested | Phase 7 |
| `RunRequest` takes the level and raft straight from `AppRoot`; no catalogue | Dev A | validated when the run is composed | Phase 9 |
| Pause panel and back handling are temporary | Dev B | decision 0004 | Phases 15, 17 |
| One frame cap of 30; the laptop's window does not always obey it | Dev A | the readout shows the measured rate; check on the phone | Phase 30 |
| Memory per frame and retry memory growth are not measured | Dev A | tests check node and subscriber counts only | Phase 30 |
| Temporary controls; fixed dead zone and curve; no safe-area handling | Dev B | decision 0005 | Phases 15, 17, 18 |
| Control scheme and thrust type are defaults, not playtest results; the raft is built on them | both | the scheme is one scene to swap | first playtest |
| Pause button answers only the first finger | Dev B | replaced with the real HUD | Phase 17 |
| Boot deadlines are guesses | Dev A | durations are logged per stage | Phase 30 |
| `RaftDefinition`, `PlaySceneAnchor` and the test water are minimal | Dev A | tests check what each must contain | Phases 9, 14 |
| Raft support model is provisional (height, pitch and roll locked; speed clamped) | Dev A | decision 0006 | Phase 8 |
| Follow camera has no collision, shake or settings | Dev B | decision 0006 | Phase 21 |
| Handling values are untuned first targets | both | one data file | first playtest |
| Draw calls and per-tick allocations with the raft are not measured | Dev A | none yet | Phase 30 |

## Rules the tests do not enforce (check in review)

The checks read source text line by line. They miss statements split over lines, references built from strings, and use of another layer through a value whose class is never named.

- Mutable data held in `const` collections or in objects reachable from a `const`.
- Randomness in rules that does not come from the run seed.
- No personal data, device identifiers or typed text in logs.
- Every `subscribe` is owned by a `SubscriptionBag` or disposed.
- Publishing a signal allocates nothing: designed for it, not measured.
- A failing signal handler is logged by the engine with its file and line, not by our log.
- Exceptions to a banned call really were reviewed by the person named.
