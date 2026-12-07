#requires -Version 5.1
# Builds the Android APK. Only the dev variant exists until Phase 2.
#   .\tools\build.ps1 -Variant dev -Version 0.1.0 -BuildNumber 1
param(
    [Parameter(Mandatory = $true)][ValidateSet('dev')][string]$Variant,
    [Parameter(Mandatory = $true)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
    [Parameter(Mandatory = $true)][ValidateRange(1, 2100000000)][int]$BuildNumber
)

$ErrorActionPreference = 'Stop'
$pinned = '4.7.2.stable'
$root = Split-Path -Parent $PSScriptRoot
$presetName = 'Android dev'

function Stop-Build([string]$message) {
    Write-Host "BUILD FAILED: $message" -ForegroundColor Red
    exit 1
}

# Runs Godot, appends its output to the log and returns the exit code and error lines.
function Invoke-Godot([string[]]$arguments) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $lines = & $godot --headless --path $root @arguments 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $ErrorActionPreference = $previous
    Add-Content -LiteralPath $log -Value $lines -Encoding utf8
    $errors = @($lines | Where-Object { $_ -match '(SCRIPT ERROR|Parse Error|^ERROR:|CHECK FAILED)' })
    return [pscustomobject]@{ Code = $code; Errors = $errors }
}

function Assert-Step($result, [string]$step) {
    if ($result.Code -ne 0 -or $result.Errors.Count -gt 0) {
        $result.Errors | Select-Object -First 10 | ForEach-Object { Write-Host $_ }
        Stop-Build "$step (exit $($result.Code)). Log: $log"
    }
}

$godot = $env:GODOT_PATH
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT_PATH', 'User') }
if (-not $godot -or -not (Test-Path -LiteralPath $godot)) {
    Stop-Build 'GODOT_PATH is not set to the Godot console executable. See docs/README.md.'
}
$actual = "$(& $godot --version)"
if (-not $actual.StartsWith($pinned)) { Stop-Build "Godot $pinned is required, found $actual." }

if (Select-String -LiteralPath (Join-Path $root 'project.godot') -Pattern 'game_dev' -Quiet) {
    Stop-Build 'game_dev must not appear in project.godot; it belongs to the dev export preset only.'
}

$commit = 'none'
$dirty = $true
$previous = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$head = git -C $root rev-parse HEAD 2>$null
if ($LASTEXITCODE -eq 0) {
    $commit = "$head"
    $dirty = [bool](git -C $root status --porcelain)
}
$ErrorActionPreference = $previous
if ($dirty) { Write-Warning 'The working tree has uncommitted changes. This build must not be handed to anyone.' }

$builds = Join-Path $root 'builds'
$output = Join-Path $builds "$BuildNumber"
New-Item -ItemType Directory -Force $output | Out-Null
New-Item -ItemType File -Force (Join-Path $builds '.gdignore') | Out-Null   # keep Godot out of build output
$apk = Join-Path $output "game-$Variant-$Version-$BuildNumber.apk"
$log = Join-Path $output 'build.log'
Remove-Item -LiteralPath $apk, $log -ErrorAction SilentlyContinue   # never report an old APK as success

$watch = [Diagnostics.Stopwatch]::StartNew()
Assert-Step (Invoke-Godot @('--import')) 'import'
Assert-Step (Invoke-Godot @('--script', 'res://tools/check_project.gd')) 'project check'

$presets = Join-Path $root 'export_presets.cfg'
$original = [IO.File]::ReadAllBytes($presets)
try {
    $text = [IO.File]::ReadAllText($presets)
    $text = $text -replace '(?m)^version/code=.*$', "version/code=$BuildNumber"
    $text = $text -replace '(?m)^version/name=.*$', "version/name=`"$Version`""
    [IO.File]::WriteAllText($presets, $text)
    $export = Invoke-Godot @('--export-debug', $presetName, $apk)
}
finally {
    [IO.File]::WriteAllBytes($presets, $original)
}

if ($export.Code -ne 0 -or $export.Errors.Count -gt 0 -or -not (Test-Path -LiteralPath $apk)) {
    Remove-Item -LiteralPath $apk -ErrorAction SilentlyContinue
    Assert-Step $export 'export'
    Stop-Build "export produced no APK. Log: $log"
}

$bytes = (Get-Item -LiteralPath $apk).Length
@(
    "result=Succeeded", "variant=$Variant", "version=$Version", "buildNumber=$BuildNumber",
    "commit=$commit", "dirty=$dirty", "godot=$actual", "bytes=$bytes",
    "seconds=$([int]$watch.Elapsed.TotalSeconds)", "distributable=no (debug key)"
) | Set-Content -LiteralPath (Join-Path $output 'summary.txt') -Encoding utf8

Write-Host "Build succeeded: $apk"
exit 0
