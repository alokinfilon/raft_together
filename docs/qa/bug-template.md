# Bug report

Copy this for each bug. Attach the report file from the debug menu.

- **Build number and variant:**
- **Phone and Android version:**
- **Level and what you were doing:**
- **What you expected:**
- **What happened:**
- **How often (always, sometimes, once):**
- **Report file:** (see below)
- **Screenshot or screen recording, if any:**

## How to get the report file

1. On a dev or qa build, tap the **debug** button at the top right (in the editor press F10).
2. Tap **write report**. The game is held while the panel is open. The path of the file is shown.
3. Pull it to the computer: `adb pull /sdcard/Android/data/<package>/files/reports/` (for the dev build the package is `com.example.game.dev`; if the folder is empty use `adb exec-out run-as com.example.game.dev ls files/reports`).
4. Attach the file. It holds the build, commit, level, run state, energy, hits, pause holds, frame cap and any active fault. It never holds a device identifier, the saved profile or typed text.

Release builds have no debug menu.
