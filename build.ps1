# Builds fps-buttons.dll against the installed OBS (import libs are generated from its DLLs).
$ErrorActionPreference = 'Stop'
$root   = $PSScriptRoot
$obsBin = 'C:\Program Files\obs-studio\bin\64bit'
$src    = Get-ChildItem "$root\deps\obs-src" -Directory | Select-Object -First 1 -ExpandProperty FullName
$qt     = "$root\deps\qt6"
$out    = "$root\build"
New-Item -ItemType Directory -Force $out | Out-Null

# Load the MSVC x64 environment
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'MSVC build tools not found' }
cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>nul && set" | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') { Set-Item "env:$($matches[1])" $matches[2] }
}

# Import libraries for obs.dll and obs-frontend-api.dll
foreach ($name in 'obs', 'obs-frontend-api') {
    $exports = dumpbin /nologo /exports "$obsBin\$name.dll" |
        Where-Object { $_ -match '^\s+\d+\s+[0-9A-F]+\s+[0-9A-F]{8}\s+(\S+)' } |
        ForEach-Object { $matches[1] }
    @("LIBRARY $name", 'EXPORTS') + $exports | Set-Content -Encoding ascii "$out\$name.def"
    lib /nologo /machine:x64 /def:"$out\$name.def" /out:"$out\$name.lib" | Out-Null
}

$inc = @(
    "$root\src", "$src\libobs", "$src\frontend\api",
    "$qt\include", "$qt\include\QtCore", "$qt\include\QtGui", "$qt\include\QtWidgets"
) | ForEach-Object { "/I`"$_`"" }

$clArgs = @('/nologo', '/LD', '/O2', '/MD', '/EHsc', '/std:c++17', '/utf-8', '/permissive-',
          '/Zc:__cplusplus', '/DUNICODE', '/D_UNICODE', '/DQT_NO_DEBUG') + $inc +
        @("$root\src\fps-buttons.cpp", "/Fo$out\\", "/Fe$out\fps-buttons.dll",
          '/link', "/LIBPATH:$out", "/LIBPATH:$qt\lib",
          'obs.lib', 'obs-frontend-api.lib', 'Qt6Core.lib', 'Qt6Gui.lib', 'Qt6Widgets.lib')
& cl @clArgs
if ($LASTEXITCODE -ne 0) { throw "cl failed ($LASTEXITCODE)" }
Write-Host "Built $out\fps-buttons.dll"
