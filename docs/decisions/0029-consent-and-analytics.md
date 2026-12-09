# 0029: consent and analytics state

- Date: 2026-12-09
- Initials: pending

## Context
Phase 29 asks for a privacy decision, a closed analytics boundary that sends nothing, and a crash reporter before anyone outside the team gets a build. The privacy owner and legal adviser are unnamed.

## Decision
- Nothing leaves the device. Analytics is `NullAnalytics` behind `ConsentGatedAnalytics`; the crash reporter is `NullCrashReporter`.
- `ConsentService` keeps its answers in `consent.dat` (denied by default; a damaged or older-policy file means denied). `set_allowed` stays on the port for a future vendor.
- The Privacy screen is information only. Switches were removed again (they did nothing and contradicted the text "no analytics collected"). They return only with an approved vendor, an age and parental-consent decision and legal review.
- The event list is final and typed: `AnalyticsEvent` has `kind`, `content_id`, `value`, `duration_ms` and nothing else; seven kinds (app ready, run started, run finished, checkpoint reached, load failed, save recovered, settings changed). `RunAnalyticsMapper` (one per run, disposed with it) and `AppAnalyticsMapper` (app lifetime) are the only code that makes events. The run id is never sent. Boot time is a bucket (0 to 3); a setting's value is on or off (0 or 1), other settings send 0; only a profile that was recovered, started fresh or read-only is counted. `RUN_STARTED` carries how many runs were started in this app session.
- A crash adapter is chosen once at boot (stage "optional services"); a later consent change would apply at the next start. Say so on the screen when a vendor exists.

## Consequences
Still open and blocking any external build: privacy owner, legal adviser, crash vendor and symbolication, the data inventory, the D-12 network capture. No analytics vendor exists, so every event ends in `NullAnalytics`. `consent.dat` must be excluded from Android backup (backup is off today; Phase 31 makes it explicit).

## Verification
`tests/unit/test_services.gd` and `test_settings_store.gd` (denied by default, kept, damaged means denied, gate drops and never replays); `tests/play/test_menu.gd` (the screen has no consent switch); `tests/unit/test_analytics_mappers.gd` (event shape, each mapper, nothing through a denied gate); `tests/play/test_analytics_flow.gd` (a real run is counted with consent and sends nothing without it).
