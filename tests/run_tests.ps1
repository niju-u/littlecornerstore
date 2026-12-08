# Runs the Little Corner Store automated test suite headlessly.
# Usage (from the project folder):   .\tests\run_tests.ps1
# Optional: $env:GODOT = "C:\path\to\Godot_v4.x_console.exe"
#           .\tests\run_tests.ps1 -Only test_save_manager
param([string]$Only = "")

$godot = if ($env:GODOT) { $env:GODOT } else { "C:\Godot\Godot_v4.7.2-stable_win64_console.exe" }
if (-not (Test-Path $godot)) { Write-Error "Godot not found at '$godot'. Set `$env:GODOT."; exit 2 }
$project = Split-Path -Parent $PSScriptRoot

& $godot --headless --path $project --import | Out-Null
$userArgs = @()
if ($Only) { $userArgs = @("--", "--only=$Only") }
& $godot --headless --path $project "res://tests/test_runner.tscn" @userArgs
exit $LASTEXITCODE
