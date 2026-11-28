# Downloads what build.ps1 needs: the OBS source (headers) and OBS's prebuilt Qt6,
# matching the OBS version installed on this machine (or -ObsVersion).
param([string]$ObsVersion)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$deps = "$PSScriptRoot\deps"

if (-not $ObsVersion) {
    $exe = 'C:\Program Files\obs-studio\bin\64bit\obs64.exe'
    if (-not (Test-Path $exe)) { throw 'OBS not found; pass -ObsVersion 33.0.3' }
    $ObsVersion = (Get-Item $exe).VersionInfo.ProductVersion.Trim()
}
Write-Host "OBS version: $ObsVersion"

if (Test-Path $deps) { Remove-Item -Recurse -Force $deps }
New-Item -ItemType Directory -Force $deps | Out-Null

Invoke-WebRequest "https://github.com/obsproject/obs-studio/archive/refs/tags/$ObsVersion.zip" -OutFile "$deps\obs-src.zip"
Expand-Archive "$deps\obs-src.zip" "$deps\obs-src" -Force
$src = Get-ChildItem "$deps\obs-src" -Directory | Select-Object -First 1 -ExpandProperty FullName

$presets = Get-Content "$src\CMakePresets.json" -Raw | ConvertFrom-Json
$qtDep = $presets.configurePresets | Where-Object name -eq 'dependencies' |
    ForEach-Object { $_.vendor.'obsproject.com/obs-studio'.dependencies.qt6 }
$qtVer  = $qtDep.version
$qtHash = $qtDep.hashes.'windows-x64'
Write-Host "Qt deps: $qtVer"

Invoke-WebRequest "$($qtDep.baseUrl)/$qtVer/windows-deps-qt6-$qtVer-x64.zip" -OutFile "$deps\qt6.zip"
$hash = (Get-FileHash "$deps\qt6.zip" -Algorithm SHA256).Hash.ToLower()
if ($hash -ne $qtHash) { throw "Qt6 zip hash mismatch ($hash)" }
Expand-Archive "$deps\qt6.zip" "$deps\qt6" -Force
Remove-Item "$deps\*.zip"
Write-Host 'Done. Now run build.ps1'
