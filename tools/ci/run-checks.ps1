#requires -Version 5.1
# Everything a commit must pass. A runner calls this; so can a developer.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

# large files belong in Git LFS
$lfs = @(git -C $root lfs ls-files --name-only)
$large = @(git -C $root ls-files | Where-Object {
    $file = Join-Path $root $_
    (Test-Path -LiteralPath $file) -and (Get-Item -LiteralPath $file -Force).Length -gt 1MB -and $lfs -notcontains $_
})
if ($large.Count -gt 0) {
    Write-Host "CHECKS FAILED: large files outside LFS: $($large -join ', ')" -ForegroundColor Red
    exit 1
}

& (Join-Path $root 'tools\test.ps1')
if ($LASTEXITCODE -ne 0) { exit 1 }

$godot = $env:GODOT_PATH
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT_PATH', 'User') }
$ErrorActionPreference = 'Continue'
$lines = & $godot --headless --path $root --script res://tools/check_project.gd 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
if ($code -ne 0 -or ($lines -notcontains 'CHECK FAILURES: 0')) {
    $lines | Where-Object { $_ -match 'CHECK|SCRIPT ERROR' } | ForEach-Object { Write-Host $_ }
    Write-Host 'CHECKS FAILED: a script or scene does not load.' -ForegroundColor Red
    exit 1
}
Write-Host 'All checks passed.'
exit 0
