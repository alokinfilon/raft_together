# Risks and debt

| Risk or debt | Owner | Guard | Review |
|---|---|---|---|
| Study notes are inside the project folder and could be committed or packed | Dev A | `.gitignore`, `.gdignore`, check the APK file list | every release; better, move them out |
| Core loop not fun | both | prototype playtests before player controller work | Phase 6 start |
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
| Boot deadlines are guesses | Dev A | durations are logged per stage | Phase 30 |

## Rules the tests do not enforce (check in review)

The checks read source text line by line. They miss statements split over lines, references built from strings, and use of another layer through a value whose class is never named.

- Mutable data held in `const` collections or in objects reachable from a `const`.
- Randomness in rules that does not come from the run seed.
- No personal data, device identifiers or typed text in logs.
- Every `subscribe` is owned by a `SubscriptionBag` or disposed.
- Publishing a signal allocates nothing: designed for it, not measured.
- A failing signal handler is logged by the engine with its file and line, not by our log.
- Exceptions to a banned call really were reviewed by the person named.
