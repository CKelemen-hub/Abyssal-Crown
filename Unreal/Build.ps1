[CmdletBinding()]
param(
    [string]$EngineRoot = $env:UE_ROOT,
    [switch]$Launch,
    [switch]$Game
)
$ErrorActionPreference = 'Stop'
if ($Game -and $Launch) { throw 'Use -Launch for the editor or -Game for a game build.' }
if (-not $EngineRoot) {
    $installs = @(Get-ChildItem -Path "$env:ProgramFiles\Epic Games\UE_5.*" -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path (Join-Path $_.FullName 'Engine\Build\BatchFiles\Build.bat') })
    if ($installs.Count -ne 1) { throw 'Specify -EngineRoot with the UE5 installation folder, or set UE_ROOT.' }
    $EngineRoot = $installs[0].FullName
}
$project = Join-Path $PSScriptRoot 'AbyssalCrown.uproject'
$build = Join-Path $EngineRoot 'Engine\Build\BatchFiles\Build.bat'
$version = Join-Path $EngineRoot 'Engine\Build\Build.version'
if (!(Test-Path $build) -or !(Test-Path $version)) { throw "Incomplete Unreal installation at $EngineRoot" }
$ue = Get-Content -Raw $version | ConvertFrom-Json
if ($ue.MajorVersion -ne 5) { throw 'Abyssal Crown requires Unreal Engine 5.' }
$target = if ($Game) { 'AbyssalCrown' } else { 'AbyssalCrownEditor' }
Write-Host "Building $target with UE $($ue.MajorVersion).$($ue.MinorVersion).$($ue.PatchVersion)"
& $build $target Win64 Development "-Project=$project" -WaitMutex
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($Launch) {
    $editor = Join-Path $EngineRoot 'Engine\Binaries\Win64\UnrealEditor.exe'
    Start-Process -FilePath $editor -ArgumentList ('"' + $project + '"')
}
