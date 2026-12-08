# Raft game

An original comedy raft game for Android, made with Godot. Offline, single player. The audience includes children.

## Set up a clean machine

1. Install Git and Git LFS.
2. Download **Godot 4.7.2 stable, standard build** (not .NET) and unpack it somewhere permanent.
3. In Godot: **Editor > Manage Export Templates > Download and Install** (4.7.2).
4. Install JDK 17 and the Android SDK (platform-tools, build-tools, platform 36, command-line tools).
5. In Godot: **Editor > Editor Settings > Export > Android**: set the Java SDK path and the Android SDK path. Godot creates a debug keystore.
6. Set the user environment variable `GODOT_PATH` to the **console** executable (`Godot_v4.7.2-stable_win64_console.exe`), then open a new terminal.
7. Clone the repository and run `git lfs pull`.

## Open and play

In Godot's project list choose **Import**, pick `project.godot` in the repository root, then press F5. The game starts at `scenes/bootstrap.tscn`; F6 on `scenes/play.tscn` is redirected there. Other scenes cannot be played on their own. In a run: A and D or the arrow keys steer, Space or W thrusts, and the mouse can press the on-screen controls. Escape opens the pause menu, and so does leaving the game window. During a run the **dev** button forces a win or a loss and hides the HUD. Development builds show the run phase, tick, holds, frame rate and current input in the top right corner.

## Menus

Home, then the level list. The first start shows a welcome. In a development build, **dev save** on the menu erases progress or chooses which start-up message the next start shows, without touching the real save. What is deliberately unfinished: `debt.md`.

## Levels

See `levels.md`. Changing values: `tuning-log.md`. Content ids: `asset-id-register.md`.

## Text

Every word a player sees is in `data/text/text.csv`. Add the key there, then open the project once (or run the checks) so the table is imported, and commit the `.translation` file with it. Run a development build with `-- --pseudo-text` (after a lone `--`) to find text that is not from the table.

## Saved data

See `save.md`. The kill test is `.\tools\ci\kill-during-commit.ps1`; the update test is `test-procedures/d-08.md`.

## Check your work

```powershell
.\tools\ci\run-checks.ps1
```

This runs the tests (layer boundaries, banned calls, folder and settings rules, unit tests) and loads every script and scene. See `runner.md` for the automated version.

## Build the Android APK

```powershell
.\tools\build.ps1 -Variant dev -Version 0.1.0 -BuildNumber 1
```

Variants: `dev` (debug build), `qa` (release build with development code) and `release` (without it). `qa` and `release` need a committed tree. All are signed with the debug key and must not be published.

The tests run first. The APK, log and summary are written to `builds\<BuildNumber>\`. A non-zero exit code means no usable APK.

Install on a phone with USB debugging enabled (`adb` is in the Android SDK's `platform-tools`):

```powershell
adb install -r builds\1\game-dev-0.1.0-1.apk
adb logcat -s godot
```

## Rules

- No analytics, ad, billing or network add-on.
- Every add-on, asset, permission or data flow gets a register entry in the same change.
- Never commit keys or passwords. Keystores stay outside the repository.
- Nothing from any other game enters this repository.
- Builds handed to another person come from `tools\build.ps1` on a committed revision.
