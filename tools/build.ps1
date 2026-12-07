#requires -Version 5.1
# Runs the tests, then builds the Android APK. None of the variants may be published yet:
# all are signed with the debug key.
#   .\tools\build.ps1 -Variant dev|qa|release -Version 0.1.0 -BuildNumber 1
param(
    [Parameter(Mandatory = $true)][ValidateSet('dev', 'qa', 'release')][string]$Variant,
    [Parameter(Mandatory = $true)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
    [Parameter(Mandatory = $true)][ValidateRange(1, 2100000000)][int]$BuildNumber
)

$ErrorActionPreference = 'Stop'
$pinned = '4.7.2.stable'
$root = Split-Path -Parent $PSScriptRoot
$presetName = "Android $Variant"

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
if ($dirty -and $Variant -ne 'dev') {
    Stop-Build "$Variant builds need a clean, committed tree."
}
if ($dirty) { Write-Warning 'The working tree has uncommitted changes. This build must not be handed to anyone.' }

$builds = Join-Path $root 'builds'
$output = Join-Path $builds "$BuildNumber"
New-Item -ItemType Directory -Force $output | Out-Null
New-Item -ItemType File -Force (Join-Path $builds '.gdignore') | Out-Null   # keep Godot out of build output
$apk = Join-Path $output "game-$Variant-$Version-$BuildNumber.apk"
$log = Join-Path $output 'build.log'
Remove-Item -LiteralPath $apk, $log -ErrorAction SilentlyContinue   # never report an old APK as success

$watch = [Diagnostics.Stopwatch]::StartNew()
& (Join-Path $PSScriptRoot 'test.ps1') -ResultFile (Join-Path $output 'test-results.txt')
if ($LASTEXITCODE -ne 0) { Stop-Build 'tests failed' }
Assert-Step (Invoke-Godot @('--import')) 'import'
Assert-Step (Invoke-Godot @('--script', 'res://tools/check_project.gd')) 'project check'

$presets = Join-Path $root 'export_presets.cfg'
$original = [IO.File]::ReadAllBytes($presets)
$configPath = Join-Path $root 'data\config\build_config.tres'
$originalConfig = [IO.File]::ReadAllBytes($configPath)
try {
    $text = [IO.File]::ReadAllText($presets)
    $text = $text -replace '(?m)^version/code=.*$', "version/code=$BuildNumber"
    $text = $text -replace '(?m)^version/name=.*$', "version/name=`"$Version`""
    [IO.File]::WriteAllText($presets, $text)
    $mode = '--export-debug'
    if ($Variant -ne 'dev') {
        # Release settings, signed with Godot's debug keystore. Its user and password are the
        # public Android defaults, not secrets. Real signing arrives in Phase 34.
        $mode = '--export-release'
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = Join-Path $env:APPDATA 'Godot\keystores\debug.keystore'
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'androiddebugkey'
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = 'android'
    }
    $levels = @{ dev = 0; qa = 1; release = 2 }   # verbose, info, warning
    $config = [IO.File]::ReadAllText($configPath)
    $config = $config -replace '(?m)^channel = .*$', "channel = `"$Variant`""
    $config = $config -replace '(?m)^log_level = .*$', "log_level = $($levels[$Variant])"
    $config = $config -replace '(?m)^version = .*$', "version = `"$Version`""
    $config = $config -replace '(?m)^commit = .*$', "commit = `"$($commit.Substring(0, [Math]::Min(7, $commit.Length)))`""
    [IO.File]::WriteAllText($configPath, $config)
    $export = Invoke-Godot @($mode, $presetName, $apk)
}
finally {
    [IO.File]::WriteAllBytes($presets, $original)
    [IO.File]::WriteAllBytes($configPath, $originalConfig)
    Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH, Env:GODOT_ANDROID_KEYSTORE_RELEASE_USER,
        Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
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
