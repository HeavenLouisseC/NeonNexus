param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("windows_debug", "windows_release", "android_debug", "android_release", "android_aab")]
    [string]$Target,

    [string]$GodotExe = "",

    [switch]$UseLocalPresetKeystore
)

$ErrorActionPreference = "Stop"

# Resolve project root cleanly from script location (zero hardcoded user paths)
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ProjectFile = Join-Path $ProjectRoot "project.godot"
$PresetsFile = Join-Path $ProjectRoot "export_presets.cfg"

if (-not (Test-Path $ProjectFile)) {
    Write-Error "project.godot not found at: $ProjectRoot"
    exit 1
}
if (-not (Test-Path $PresetsFile)) {
    Write-Error "export_presets.cfg not found at: $ProjectRoot"
    exit 1
}

# Locate Godot 4.7.2 console executable
function Resolve-GodotExecutable([string]$ExplicitPath) {
    if (-not [string]::IsNullOrWhiteSpace($ExplicitPath) -and (Test-Path $ExplicitPath)) {
        return (Resolve-Path $ExplicitPath).Path
    }
    if (-not [string]::IsNullOrWhiteSpace($env:GODOT_EXE) -and (Test-Path $env:GODOT_EXE)) {
        return (Resolve-Path $env:GODOT_EXE).Path
    }
    foreach ($cmdName in @("godot4", "godot", "Godot_v4.7.2-stable_win64_console.exe")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    $candidates = @(
        (Join-Path $env:USERPROFILE "Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"),
        (Join-Path $env:USERPROFILE "Downloads\Godot_v4.7.2-stable_win64_console.exe"),
        (Join-Path $env:ProgramFiles "Godot\Godot_v4.7.2-stable_win64_console.exe")
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { return $c }
    }
    return ""
}

$GodotBin = Resolve-GodotExecutable $GodotExe
if ([string]::IsNullOrWhiteSpace($GodotBin)) {
    Write-Error "Godot 4.7.2 executable not found. Set GODOT_EXE environment variable or pass -GodotExe <path>."
    exit 2
}

$TargetMap = @{
    "windows_debug" = @{
        Preset = "Windows Desktop (Debug)"
        Mode   = "--export-debug"
        Output = "builds/windows/debug/NeonNexus.exe"
        Extra  = "builds/windows/debug/NeonNexus.pck"
        NeedsReleaseSign = $false
        NeedsGradle = $false
    }
    "windows_release" = @{
        Preset = "Windows Desktop (Release)"
        Mode   = "--export-release"
        Output = "builds/windows/release/NeonNexus.exe"
        Extra  = "builds/windows/release/NeonNexus.pck"
        NeedsReleaseSign = $false
        NeedsGradle = $false
    }
    "android_debug" = @{
        Preset = "Android Debug APK"
        Mode   = "--export-debug"
        Output = "builds/android/debug/NeonNexus-debug.apk"
        Extra  = ""
        NeedsReleaseSign = $false
        NeedsGradle = $false
    }
    "android_release" = @{
        Preset = "Android Release APK"
        Mode   = "--export-release"
        Output = "builds/android/release/NeonNexus-release.apk"
        Extra  = ""
        NeedsReleaseSign = $true
        NeedsGradle = $false
    }
    "android_aab" = @{
        Preset = "Android Release AAB"
        Mode   = "--export-release"
        Output = "builds/android/release/NeonNexus-release.aab"
        Extra  = ""
        NeedsReleaseSign = $true
        NeedsGradle = $true
    }
}

$Cfg = $TargetMap[$Target]
$PresetName = $Cfg.Preset
$PresetsText = Get-Content -Path $PresetsFile -Raw
if ($PresetsText -notmatch ("name=`"" + [regex]::Escape($PresetName) + "`"")) {
    Write-Error "Export preset '$PresetName' was not found in export_presets.cfg."
    exit 3
}

if ($Cfg.NeedsGradle) {
    $GradleDir = Join-Path $ProjectRoot "android\build"
    if (-not (Test-Path (Join-Path $GradleDir "build.gradle"))) {
        Write-Error "Android Gradle build template is not installed at '$GradleDir'. Install official Godot 4.7.2 Android Build Template first."
        exit 4
    }
}

if ($Cfg.NeedsReleaseSign) {
    $hasEnvSign = (
        -not [string]::IsNullOrWhiteSpace($env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH) -and
        -not [string]::IsNullOrWhiteSpace($env:GODOT_ANDROID_KEYSTORE_RELEASE_USER) -and
        -not [string]::IsNullOrWhiteSpace($env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD)
    )
    if (-not $hasEnvSign -and -not $UseLocalPresetKeystore) {
        Write-Error "Production release signing credentials are not set. Set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER, and GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD in your local shell (see docs/ANDROID_SIGNING_GUIDE.md), or pass -UseLocalPresetKeystore if configured locally in Godot."
        exit 8
    }
    if ($hasEnvSign -and -not (Test-Path $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH)) {
        Write-Error "GODOT_ANDROID_KEYSTORE_RELEASE_PATH does not exist on disk."
        exit 9
    }
}

$OutputFull = Join-Path $ProjectRoot ($Cfg.Output -replace "/", "\")
$OutputDir = Split-Path -Parent $OutputFull
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
}

# Keep headless CLI exports isolated from live Godot MCP runtime
$env:GODOT_MCP_RUNTIME = "0"

# Prevent background Gradle daemon from holding CLI stdout open after export
if ($Cfg.NeedsGradle) {
    if ([string]::IsNullOrWhiteSpace($env:GRADLE_OPTS)) {
        $env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"
    } elseif ($env:GRADLE_OPTS -notmatch "org\.gradle\.daemon") {
        $env:GRADLE_OPTS = "$($env:GRADLE_OPTS) -Dorg.gradle.daemon=false"
    }
}

Write-Output "=== NEON NEXUS EXPORT ==="
Write-Output "Target      : $Target"
Write-Output "Godot       : $GodotBin"
Write-Output "Preset      : $PresetName ($($Cfg.Mode))"
Write-Output "Output Path : $OutputFull"

& $GodotBin --headless --path $ProjectRoot $Cfg.Mode $PresetName $OutputFull
$ExportExit = $LASTEXITCODE
if ($ExportExit -ne 0) {
    Write-Error "Godot export failed with exit code $ExportExit."
    exit $ExportExit
}

if (-not (Test-Path $OutputFull)) {
    Write-Error "Expected build output was not created: $OutputFull"
    exit 5
}

$MainItem = Get-Item $OutputFull
if ($MainItem.Length -le 0) {
    Write-Error "Build output is empty (0 bytes): $OutputFull"
    exit 6
}

Write-Output ("VERIFIED    : {0} ({1:N0} bytes)" -f $MainItem.FullName, $MainItem.Length)

if (-not [string]::IsNullOrWhiteSpace($Cfg.Extra)) {
    $ExtraFull = Join-Path $ProjectRoot ($Cfg.Extra -replace "/", "\")
    if (-not (Test-Path $ExtraFull)) {
        Write-Error "Expected companion pack file was not created: $ExtraFull"
        exit 7
    }
    $ExtraItem = Get-Item $ExtraFull
    Write-Output ("VERIFIED    : {0} ({1:N0} bytes)" -f $ExtraItem.FullName, $ExtraItem.Length)
}

Write-Output "EXPORT SUCCESS."
exit 0
