# Interruption sheet (Phase 31)

One copy per build and phone. Run each row on the phone, note pass or fail and what you saw. Everything here needs the phone; the logic behind the rows is covered by `tests/play/test_run_lifetime.gd`.

Build number: ____  Phone and Android version: ____  Date: ____  Tester: ____

| # | Do this | Expected | Result |
|---|---|---|---|
| 1 | In a run, press Home, wait 10 s, return | Pause menu shown; no progress lost; resume counts down | |
| 2 | In a run, open recent apps and return | Same as 1 | |
| 3 | In a run, pull down the notification shade, close it | Pause menu shown | |
| 4 | In a run, receive a phone call (or alarm), then return | Pause menu; sound back | |
| 5 | During the countdown, lock the screen for 10 s, unlock | Countdown did not advance; Pause menu | |
| 6 | During level loading, press Home and return | Load finishes or is cancelled; if ready it opens paused | |
| 7 | On the Result screen, press Home and return | Result already saved; menu works | |
| 8 | Win a level, swipe the app away, reopen | Next level is unlocked | |
| 9 | Unplug or connect headphones, and Bluetooth, during a run | No crash; sound goes to the right place | |
| 10 | Turn on airplane mode, play a level | Everything works | |
| 11 | Rotate between both landscape directions in a menu and in a run | Layout stays inside the safe area; controls reachable | |
| 12 | On a tall or notched phone, check HUD buttons and thumbs | Nothing under the notch or gesture bar | |
| 13 | Switch the OS battery saver on, play a minute | No crash; note frame rate (60 FPS mode off by default) | |
| 14 | Install a newer build over this one with `adb install -r` | Progress kept (see D-08) | |
| 15 | Back up and restore (`docs/test-procedures`, backup is off) | Nothing restored; the app starts fresh without a notice about corrupt data | |

Gaps (rows not run, with owner and date): ____
