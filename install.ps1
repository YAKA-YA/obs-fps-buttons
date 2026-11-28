# Installs fps-buttons.dll for the current machine (no admin needed).
# If OBS is running, waits until it is closed, then copies the plugin.
param([string]$Dll = "$PSScriptRoot\build\fps-buttons.dll")
$ErrorActionPreference = 'Stop'
$dst = "$env:ProgramData\obs-studio\plugins\fps-buttons\bin\64bit"
if (-not (Test-Path $Dll)) { $Dll = "$PSScriptRoot\fps-buttons.dll" }  # release zip layout
if (-not (Test-Path $Dll)) { throw "fps-buttons.dll not found" }

if (Get-Process obs64 -ErrorAction SilentlyContinue) {
    Write-Host 'OBS is running - close it and the plugin will be installed automatically...'
    while (Get-Process obs64 -ErrorAction SilentlyContinue) { Start-Sleep -Milliseconds 500 }
    Start-Sleep -Seconds 1
}
New-Item -ItemType Directory -Force $dst | Out-Null
Copy-Item $Dll $dst -Force
Write-Host "Installed to $dst - start OBS."
