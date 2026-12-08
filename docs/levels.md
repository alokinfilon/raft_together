# Making a level

1. Create it (name in lower case letters, digits and underscores; length in metres, at least 40):

   ```powershell
   & $env:GODOT_PATH --headless --path . --script res://tools/new_level.gd -- harbour_01 120
   ```

   This writes `scenes/levels/level_harbour_01.tscn` and `data/levels/level_harbour_01.tres`, and adds `level.harbour.01` to the end of the catalogue. Close the project in the editor first, or reload it afterwards.
2. Edit the scene. The course runs towards -Z and the raft starts at the node named `Start`. Guidance points are the children of `Waypoints`.
   Hazards and pickups are the scenes in `scenes/hazards` and `scenes/pickups`: instance one into the level and move it. Do not scale it. What it costs or gives is its definition in `data/hazards` or `data/pickups`; a new definition also goes into the catalogue's list. A new static hazard needs no code.

   To spawn things during play, add a `SpawnerComponent` node, give it a prefab (`hazard_drifter.tscn` is one) and set the times. `max_live` must cover `lifetime_seconds / every_seconds`, rounded up. The prefab's root is a contact zone, or a mover whose `carries` names one.
3. After adding or removing a finish, checkpoint, hazard, pickup, mover or spawner, select the level root and press **Collect**. Checkpoints are numbered in tree order.
4. Set `play_bounds` on the root so it covers the whole course; leaving it counts as a hit.
5. Run `tools\ci\run-checks.ps1`. It checks every level in the catalogue, and a bot must finish each one by following the waypoints.

To play one level directly, set `start_level_id` on the root of `scenes/play.tscn` and press F6. Do not commit that change.

A level holds no camera, UI, audio listener or world environment. Catalogue order is play order. Never reuse the id of a removed level: add it to `reserved_ids`.
