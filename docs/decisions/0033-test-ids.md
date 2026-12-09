# 0033: test ids in Godot

- Date: 2026-12-09
- Initials: pending

## Context
Phase 33 turns the tests written in every phase into one checked system: every unit case U-01 to U-18 and game case G-01 to G-16 of the testing plan exists, and the manual scripts D-01 to D-12 are written.

## Decision
- A test carries its plan id in its name: `test_u04_...`, `test_g07_...`. `tests/unit/test_id_coverage.gd` fails when any of the 34 ids has no such test, and when a manual script `docs/test-procedures/d-NN.md` is missing.
- G-03 and G-11 existed under other names and were renamed. No test was added for them.
- Manual scripts D-01 to D-12 are written; D-08 existed. Each needs the phone. Results go in `docs/qa/results/`, one file per build and phone.

## Consequences
Not done: the nightly device smoke job, three green nightly runs, the device matrix, pseudo-localisation and accessibility passes, the rule-enforcement table, the signed external test readiness gate (it also needs Phases 29 and 32 finished). The runner has no phone attached. D-11 notes that no vibration or separate music switch exists.

## Verification
`tests/unit/test_id_coverage.gd`; the whole suite passes (326).
