# Content ids

An id is assigned once. After any build has left the team it is never renamed or reused: deleting a definition means moving its id to `reserved_ids` in the game catalogue and marking it `reserved` here. The catalogue's list is what is enforced; this table mirrors it, and the checks fail when they disagree. Format: kind, then lower case words or numbers joined by dots.

The `greybox` ids are temporary: retire them before the first build for anyone outside the team.

| Id | Type | Added | Status |
|---|---|---|---|
| level.greybox.01 | level | 2026-12-08 | live |
| level.greybox.02 | level | 2026-12-08 | live |
| raft.basic.01 | raft | 2026-12-07 | live |
| tuning.default | tuning | 2026-12-08 | live |
| tuning.testing | tuning | 2026-12-10 | live |
| hazard.greybox.block | hazard | 2026-12-08 | live |
| hazard.greybox.sweeper | hazard | 2026-12-08 | live |
| hazard.greybox.outofbounds | hazard | 2026-12-08 | live |
| pickup.greybox.energy | pickup | 2026-12-08 | live |
| level.greybox.03 | level | 2026-12-09 | live |
| level.demo.wheel | level | 2026-12-11 | live |
| level.demo.swing | level | 2026-12-11 | live |
| pickup.coin | pickup | 2026-12-10 | live |
| hazard.river.roller | hazard | 2026-12-10 | live |
