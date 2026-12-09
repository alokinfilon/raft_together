# 0029: consent and analytics state

- Date: 2026-12-09
- Initials: pending

## Context
Phase 29 asks for a privacy decision, a closed analytics boundary that sends nothing, and a crash reporter before anyone outside the team gets a build. The privacy owner and legal adviser are unnamed.

## Decision
- Nothing leaves the device. Analytics is `NullAnalytics` behind `ConsentGatedAnalytics`; the crash reporter is `NullCrashReporter`.
- `ConsentService` keeps its answers in `consent.dat` (denied by default; a damaged or older-policy file means denied). `set_allowed` stays on the port for a future vendor.
- The Privacy screen is information only. Switches were removed again (they did nothing and contradicted the text "no analytics collected"). They return only with an approved vendor, an age and parental-consent decision and legal review.
- A crash adapter is chosen once at boot (stage "optional services"); a later consent change would apply at the next start. Say so on the screen when a vendor exists.

## Consequences
Still open and blocking any external build: privacy owner, legal adviser, crash vendor and symbolication, the typed event list and run/app mappers, the data inventory, the D-12 network capture. `consent.dat` must be excluded from Android backup (backup is off today; Phase 31 makes it explicit).

## Verification
`tests/unit/test_services.gd` and `test_settings_store.gd` (denied by default, kept, damaged means denied, gate drops and never replays); `tests/play/test_menu.gd` (the screen has no consent switch).
