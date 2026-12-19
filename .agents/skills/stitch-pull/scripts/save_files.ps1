<#
Saves files returned by the Stitch MCP `file_get` tool to the project.

Usage (from the project root):
  powershell -ExecutionPolicy Bypass -File .agents/skills/stitch-pull/scripts/save_files.ps1 `
      -FileGetOutput <path to the saved file_get output .txt/.json> `
      -Map <path to a JSON map file>

The map file is a JSON object: { "<stitch path>": "<project-relative destination>", ... }
for example { "images/vfx_dagger_purple_lightning.jpg": "art/reference/stitch/stitch_dagger_vfx_lightning.jpg" }

Text files (HTML) are written as UTF-8, binary files are base64-decoded.
Prints one line per file: SAVED / SAME (unchanged) / CHANGED / SKIPPED (not in map) / MISSING.
#>
param(
    [Parameter(Mandatory = $true)][string]$FileGetOutput,
    [Parameter(Mandatory = $true)][string]$Map
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Web.Extensions
$ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$ser.MaxJsonLength = [int]::MaxValue

$data = $ser.DeserializeObject([IO.File]::ReadAllText((Resolve-Path $FileGetOutput)))
$targets = $ser.DeserializeObject([IO.File]::ReadAllText((Resolve-Path $Map)))
$root = (Get-Location).Path

foreach ($e in $data['fileEntries']) {
    if ($null -eq $e -or -not $e.ContainsKey('path')) { continue }
    $p = $e['path']
    if (-not $targets.ContainsKey($p)) { Write-Output "SKIPPED  $p (not in map)"; continue }
    $dest = Join-Path $root $targets[$p]
    if ($dest.Length -ge 240) { Write-Output "TOO-LONG $dest ($($dest.Length) chars, keep paths under 240)"; continue }
    if ($e.ContainsKey('data')) { $bytes = [Convert]::FromBase64String($e['data']) }
    elseif ($e.ContainsKey('content')) { $bytes = (New-Object System.Text.UTF8Encoding $false).GetBytes($e['content']) }
    else { Write-Output "MISSING  $p (no data)"; continue }

    $status = 'SAVED  '
    if (Test-Path $dest) {
        $old = [IO.File]::ReadAllBytes($dest)
        $same = ($old.Length -eq $bytes.Length) -and ([Convert]::ToBase64String($old) -eq [Convert]::ToBase64String($bytes))
        if ($same) { Write-Output "SAME     $($targets[$p])"; continue }
        $status = 'CHANGED'
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    [IO.File]::WriteAllBytes($dest, $bytes)
    Write-Output "$status  $($targets[$p])  ($($bytes.Length) bytes)"
}
foreach ($k in $targets.Keys) {
    $found = $false
    foreach ($e in $data['fileEntries']) { if ($e -and $e['path'] -eq $k) { $found = $true } }
    if (-not $found) { Write-Output "MISSING  $k (not in file_get output)" }
}
