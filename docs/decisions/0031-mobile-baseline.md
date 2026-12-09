# 0031: mobile baseline

- Date: 2026-12-09
- Initials: pending

## Context
Phase 31 asks for correct behaviour on real phones. Much of its code already exists from earlier phases; the rest needs a phone or a decision.

## Decision
- **Already in place and tested:** `LifecycleRelay` reduces duplicate and reordered notifications to one state; the suspend handler holds the game, releases input and saves; resume during a run lands on the Pause menu before any hold is released; the effect pool trims itself on a low-memory warning; `SafeArea` follows the display's safe area on phones.
- **Added now:** a test that the countdown does not advance while the app is away; `tests/unit/test_android_config.gd` (arm64 only, backup off, three distinct package names); the interruption sheet `docs/qa/interruptions/README.md`.
- **Backup:** Android backup is off in all three presets. So `consent.dat`, `profile.sav` and settings never leave the phone. Turning it on later needs a rule file that excludes `profile.tmp`, the quarantine folder and `consent.dat`, and a restore test.
- **OS battery saver:** Godot offers no query for it, so none is built. The player's own switch decides: 60 FPS mode is off by default (30 FPS).
- **Not built:** device-tier exceptions (they need the tiers of Phase 30), a power-state adapter, a tablet layout, and the `adb` helper scripts.

## Consequences
The interruption sheet, P-07, D-05, D-07 and D-10 and the battery baseline all need the phone. Low-memory handling covers effects only; no other cache exists to drop yet.

## Verification
`tests/play/test_run_lifetime.gd`, `tests/unit/test_android_config.gd`, and the existing lifecycle tests.
