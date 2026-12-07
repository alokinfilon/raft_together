# Build runner

**Not set up yet.** Until it is, run `.\tools\ci\run-checks.ps1` before every commit that changes code, and never merge on a failure.

## To set one up

1. A Windows machine that stays on, with the setup steps in `README.md` completed, including `GODOT_PATH` for the account the runner uses.
2. Register it as a self-hosted runner on the Git host with the labels `windows` and `godot`. Keep any token in the host's secret store, never in the repository.
3. Copy `tools/ci/checks.yml` to `.github/workflows/checks.yml`.
4. On the host, make the `checks` status required for `main` and forbid direct pushes.
5. Prove it: push a branch with a failing test and confirm it cannot be merged.
