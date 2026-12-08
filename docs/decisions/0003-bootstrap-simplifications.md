# 0003: bootstrap, temporary deviation and simplifications

- Date: 2026-12-07
- Initials: pending

## Context
Phase 3 builds the composition root, the boot order and the scene flow. The screen router (R-36) does not exist until Phase 15.

## Decision

**Temporary deviation from R-36.** `AppRoot` wires the placeholder menu's signals to `AppFlow` and shows or hides its parts. It expires in Phase 15, when the router replaces `PlaceholderMenuView`.

**Differences from the phase file:**

| Phase file | Built | Reason |
|---|---|---|
| one class per boot stage | one `BootStage` class holding a name, a deadline and a callable | most stages are empty; a stage gets its own class when it has behaviour worth separating |
| development seam compiled only in dev | `src/boot/dev_seam/` is loaded by path when the feature is `editor` or `game_dev`, and the release export excludes the folder | GDScript has no conditional compilation |
| a late `Wrap` throws | `wrap` returns false | GDScript has no exceptions |
| editor hook for any scene, with a start request | only F6 on `play.tscn` is redirected to `bootstrap.tscn` | there is no other playable scene yet; extend with the first one |
| one event system, one audio listener | neither node exists | Godot provides both |

`quit_on_go_back` is off. At Phase 3 the back gesture did nothing; since Phase 4 it pauses a run, and since Phase 9 it also cancels a load. Menu navigation belongs to Phase 15.

## Consequences
"Any scene is playable in the editor" holds for `bootstrap.tscn` and `play.tscn` only.

## Verification
`tests/play/test_boot.gd` covers boot, fallbacks, consent and scene flow; builds are checked for the absence of the development seam.
