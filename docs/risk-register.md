# Risks and debt

| Risk or debt | Owner | Guard | Review |
|---|---|---|---|
| Study notes are inside the project folder and could be committed or packed | Dev A | `.gitignore`, `.gdignore`, check the APK file list | every release; better, move them out |
| Core loop not fun | both | prototype playtests before player controller work | Phase 6 start |
| No automated tests or checks beyond "everything loads" | Dev A | Phase 2 | Phase 2 |
| Only a dev build variant, debug key, APK only | Dev A | Phase 2, then Phase 34 | Phase 34 |
| No remote repository, so the work exists on one laptop | Dev A | choose a host and push | now |
| Office firewall blocks large-file uploads to GitHub | Dev A | use another network when the first binary asset is added | first binary asset |
| Prebuilt export template fixes the API levels and cannot produce an app bundle | Dev A | switch to a Gradle build | Phase 34 |
| Godot installed under a downloads folder | Dev A | move to a permanent folder and update `GODOT_PATH` | soon |
| `device_check.tscn` is temporary | Dev A | removed with the bootstrap scene | Phase 3 |
