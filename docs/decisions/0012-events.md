# 0012: events in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 12 completes the signal catalogue before saving, screens and sound start listening. The phase file is written for Unity.

## Decision
The catalogue, ordering rules and audit are in [../events.md](../events.md). `EVENTS` is a new log category, also added to the design document 34.

| Phase file | Built | Reason |
|---|---|---|
| `ISignalObserver` | the `observer` callable `EventSignal` already had | one function needs no interface |
| payloads are structs | small `RefCounted` classes | GDScript has no structs |
| validator for `UnityEvent` and C# `event` | `tools/checks/event_rules.gd`: no signal wiring in scenes, `signal` only in views, no discarded subscription | the same three risks in Godot |
| publishing allocates nothing | not measured | GDScript gives no allocation counter per call |

The discarded-subscription check reads one line at a time: it misses a call split over lines.

## Verification
`tests/unit/test_event_signal.gd`, `tests/play/test_event_leaks.gd`, `tests/unit/test_project_rules.gd`.
