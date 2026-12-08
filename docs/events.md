# Events

An event states a past fact; any number of parties, including none, may react. Anything that must happen is a direct call.

## Signals

| Signal | Published by | Listeners now | Listener's bag |
|---|---|---|---|
| `RunEvents.phase_changed` | `RunStateMachine` | composer (input reset) | run |
| `RunEvents.energy_changed` | `RunReferee`, when the whole number shown changes | readout | run |
| `RunEvents.hazard_hit` | `RunReferee` | readout | run |
| `RunEvents.checkpoint_reached` | `RunReferee` | readout | run |
| `RunEvents.pickup_collected` | `RunReferee` | composer (hides the pickup) | run |
| `RunEvents.run_finished` | `RunReferee`, once | the app first (result screen) | run |
| `AppEvents.app_state_changed` | `AppFlow` | app, platform policy, signal diagnostics | app, policy, tool |
| `AppEvents.pause_changed` | `PauseService` | app, platform policy, composer | app, policy, run |
| `AppEvents.lifecycle_changed` | `LifecycleRelay` | none | |
| `AppEvents.low_memory` | `LifecycleRelay` | none | |
| `AppEvents.profile_saved` | `ProfileRepository`, after every write attempt | app (save failure notice) | app |
| `AppEvents.settings_changed` | `ConfigSettingsStore`, on change only | none | |

`ConsentService.changed` is a signal of that service, not of a hub; nobody listens yet.

## Order

- Dispatch is immediate, on the main thread, in subscription order. Do not rely on the order, except the one below.
- The composer subscribes the app's result handler before anything else, so the result screen is up when others hear.
- In one tick the referee asks for at most one phase change (the machine publishes `phase_changed` inside that call), then publishes pickups, hit, checkpoint, energy and result.
- A `phase_changed` listener cannot change the phase: the machine refuses.
- On leaving the app, the suspend handler is called directly first; `lifecycle_changed` is published afterwards.
- A listener that wants to retry or leave defers the call.

## Audit (2026-12-08)

| Question | Answer |
|---|---|
| Does a rule, grant, save, phase change or load depend on someone listening? | No. A run with no presentation listeners gives the same result (tested). Hiding a pickup does depend on it, which is presentation: the referee already counts it once. |
| Is a signal named as an order? | No. |
| Is a continuous value published that should be read instead? | No. Speed and pose are read; energy is published only when the number shown changes. |
| Are engine signals declared outside views? | No; checked by `tools/checks/event_rules.gd`. |
| Does a run object listen to `AppEvents` without the run's bag? | No. |
| Does only the app act on `run_finished`? | Yes. `AppFlow` saves by direct call before showing it (Phase 13). |

Open findings: none.

Development builds log each publication under `EVENTS` (not energy) and, on every return to the menu, name any app signal whose listener count changed.
