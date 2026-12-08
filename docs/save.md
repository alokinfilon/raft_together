# Saved data

All files are in `user://`: on Android the app's private storage, removed on uninstall.

| File | Holds | Only writer |
|---|---|---|
| `profile.sav`, `profile.bak`, `profile.tmp`, `quarantine/` (newest three) | progress | `FileSaveStore`, called only by `ProfileRepository` |
| `settings.cfg` | device preferences | `ConfigSettingsStore` |
| `consent.dat` | what the player allowed | `ConsentService` |

## The profile

```json
{"schemaVersion": 1, "savedAtUtc": "...Z", "checksum": "sha256-hex",
 "payload": "{\"levels\":{},\"cosmetics\":{\"unlocked\":[],\"selected\":{}},\"milestones\":[],\"appliedRunIds\":[]}"}
```

`payload` is JSON text. The checksum is SHA-256 of the version, a newline and that text; it finds damage, it does not stop editing. No encryption, no personal data.

## At start

| Found | Result | Told to the player |
|---|---|---|
| no files | defaults | nothing |
| good `profile.sav` | loaded | nothing |
| bad or missing `.sav`, good `.bak` | bad file moved aside, backup loaded | recovered |
| both bad | moved aside, defaults | started fresh |
| newer schema, or an upgrade fails | **nothing written**, play in memory | update the game |
| a file cannot be read | nothing moved or written | error screen with retry |

## When it is written

| When | How |
|---|---|
| a run is won or lost | at once, before the result screen |
| a milestone, or reset | at once |
| a cosmetic choice | at the next of the other points |
| the app goes to the background, or quits | at once, before returning |

Writing: `.tmp`, flush, read back and verify, `.sav` becomes `.bak`, `.tmp` becomes `.sav`. Three failures in a row tell the player. Nothing about a run in progress is saved.

## Changing the format

Once any build has left the team: raise `ProfileMigrator.CURRENT`, add one migration from the previous version, add `tests/fixtures/saves/profile_v<n>.sav`, and never edit an older sample.
