# Run from PowerShell: .\tools\export_windows.ps1 -Godot "C:\Godot\Godot_v4.x-stable_win64_console.exe"
# Install matching export templates via Godot before running. Never downloads data or deletes saves.
param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if (-not (Test-Path $Godot -PathType Leaf)) { throw "Godot executable not found." }
$Godot = (Resolve-Path $Godot).Path
$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$exe = Join-Path $dist "LittleVillage.exe"
& $Godot --headless --path $root --editor --import
if ($LASTEXITCODE -ne 0) { throw "Godot import failed." }
& $Godot --headless --path $root --export-release "Windows Desktop" $exe
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $exe -PathType Leaf)) { throw "Export failed. In Godot, install the matching export templates (Editor > Manage Export Templates) then retry." }
Write-Host "Build created: $exe"
Write-Host "Launch and test the executable before any external distribution."
