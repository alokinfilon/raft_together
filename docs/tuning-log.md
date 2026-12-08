# Tuning

Change values without code:

1. Make a branch and tell the other developer which file you are editing.
2. Edit `data/tuning/tuning_default.tres` (the rules) or `data/rafts/raft_basic_01.tres` (the handling) in the Inspector. A change made while the game runs is saved to the file and applies from the next run.
3. Run `.\tools\ci\run-checks.ps1`. It checks the ranges and has the bot finish the levels.
4. Try it on the phone: `.\tools\build.ps1 -Variant dev -Version 0.1.0 -BuildNumber <n>`.
5. Add a row below, commit, and have it reviewed.

Values come from our own playtests, never from another game.

| Date | File | Value | Old → new | Why | What was seen |
|---|---|---|---|---|---|
