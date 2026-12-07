#requires -Version 5.1
# Runs the headless tests. Exit 0 only when the result file says they passed.
#   .\tools\test.ps1
param([string]$ResultFile)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $ResultFile) { $ResultFile = Join-Path $root 'builds\test-results.txt' }

$godot = $env:GODOT_PATH
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT_PATH', 'User') }
if (-not $godot -or -not (Test-Path -LiteralPath $godot)) {
    Write-Host 'TESTS FAILED: GODOT_PATH is not set. See docs/README.md.' -ForegroundColor Red
    exit 1
}

$folder = Split-Path -Parent $ResultFile
New-Item -ItemType Directory -Force $folder | Out-Null
New-Item -ItemType File -Force (Join-Path $root 'builds\.gdignore') | Out-Null
Remove-Item -LiteralPath $ResultFile -ErrorAction SilentlyContinue   # an old result is not a pass
$log = "$ResultFile.log"

$ErrorActionPreference = 'Continue'
& $godot --headless --path $root --import 2>&1 | ForEach-Object { "$_" } | Set-Content -LiteralPath $log -Encoding utf8
& $godot --headless --path $root --script res://tests/run_tests.gd -- $ResultFile 2>&1 |
    ForEach-Object { "$_" } | Add-Content -LiteralPath $log -Encoding utf8
$code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $ResultFile)) {
    Write-Host "TESTS FAILED: no result file (exit $code). Log: $log" -ForegroundColor Red
    exit 1
}
$lines = @(Get-Content -LiteralPath $ResultFile | Where-Object { $_ })
$lines | ForEach-Object { Write-Host $_ }
if ($code -ne 0 -or $lines[-1] -notmatch '^result=passed ') {
    Write-Host "TESTS FAILED. Log: $log" -ForegroundColor Red
    exit 1
}
exit 0
