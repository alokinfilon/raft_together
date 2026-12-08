#requires -Version 5.1
# D-04 on a computer: kills the game at random moments while it writes the profile over and
# over, then checks that it still loads and nothing already counted was lost. The game's
# files go to a throwaway folder, never this computer's own save. It does not replace the
# same test on the phone.
#   .\tools\ci\kill-during-commit.ps1 [-Repetitions 20]
param([int]$Repetitions = 20)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$godot = $env:GODOT_PATH
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT_PATH', 'User') }
if (-not $godot -or -not (Test-Path -LiteralPath $godot)) { Write-Host 'GODOT_PATH is not set.'; exit 1 }
# the console launcher starts a second process, and killing the first leaves it running
$engine = $godot -replace '_console\.exe$', '.exe'

$data = Join-Path ([IO.Path]::GetTempPath()) "kill-commit-$PID"
New-Item -ItemType Directory -Force $data | Out-Null
$previousData = $env:APPDATA
$env:APPDATA = $data
$failures = 0
$counted = 0
try {
    for ($round = 1; $round -le $Repetitions; $round++) {
        $wait = Get-Random -Minimum 1500 -Maximum 4000
        $game = Start-Process -FilePath $engine -PassThru -WindowStyle Hidden `
            -ArgumentList @('--headless', '--path', "`"$root`"", '--', '--commit-stress')
        Start-Sleep -Milliseconds $wait
        if (-not $game.HasExited) { $game.Kill() }
        $game.WaitForExit()

        $ErrorActionPreference = 'Continue'
        $lines = & $godot --headless --path $root -- --check-save 2>&1 | ForEach-Object { "$_" }
        $ErrorActionPreference = 'Stop'
        $report = $lines | Where-Object { $_ -match '^SAVE status=(\w+) attempts=(\d+)$' } | Select-Object -Last 1
        $good = $false
        if ($report -and $report -match '^SAVE status=(\w+) attempts=(\d+)$') {
            $status = $Matches[1]
            $attempts = [int]$Matches[2]
            $good = ($status -in 'HEALTHY', 'RECOVERED_FROM_BACKUP') -and ($attempts -ge $counted)
            if ($good) { $counted = $attempts }
        }
        if (-not $good) { $failures++ }
        Write-Host ("{0,3}: killed after {1} ms, {2}{3}" -f $round, $wait, $report, $(if ($good) { '' } else { '  FAILED' }))
    }
}
finally {
    $env:APPDATA = $previousData
    Remove-Item -LiteralPath $data -Recurse -Force -Confirm:$false
}
Write-Host "$($Repetitions - $failures) of $Repetitions passed, $counted results counted."
if ($failures -gt 0 -or $counted -eq 0) { exit 1 }
exit 0
