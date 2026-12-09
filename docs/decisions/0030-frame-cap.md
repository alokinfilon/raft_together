# 0030: 30 or 60 frames per second

- Date: 2026-12-09
- Initials: pending

## Context
Phase 30 asks for measured budgets and two quality tiers. Only a player switch exists so far.

## Decision
`PlatformPolicy` stays the only writer of the cap: 30 by default, 60 when the setting "60 FPS mode" (`settings.display.high_fps`, off by default) is on. It is applied at start and on change, and the earlier cap is restored on disposal. Physics stays at 50 Hz.

## Consequences
Not done: tiers, a device-tier list, dropping to 30 under battery saver or heat, the performance record on the phone, and the P-01 to P-08 results. Whether 60 shows smooth raft motion at a 50 Hz step (interpolation) is not checked.

## Verification
`tests/unit/test_platform_policy.gd`, and the settings test in `tests/play/test_menu.gd`.
