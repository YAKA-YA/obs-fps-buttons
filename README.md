# OBS FPS Buttons

ปุ่ม **30 / 59.94 / 60** เล็กๆ บน status bar ของ OBS Studio (ข้างตัวเลข FPS) กดสลับ FPS ได้ทันทีไม่ต้องเข้า Settings

Small **30 / 59.94 / 60** buttons in the OBS Studio status bar, right next to the FPS readout, to switch the video frame rate without opening Settings.

## Features

- Sits inside OBS's own status bar as its own segment, so it picks up the current theme's divider and spacing
- The active frame rate is highlighted; it re-syncs every second if you change FPS in Settings or switch profiles
- Writes the value to the profile (`Video → Common FPS Values`), so Settings shows the same thing
- OBS can't change FPS while Stream, Record, Replay Buffer or Virtual Camera is running. In that state the buttons do nothing and a tooltip explains why

## Install (Windows x64)

1. Download `obs-fps-buttons-<version>-windows-x64.zip` from [Releases](../../releases)
2. Unzip it and right-click `install.ps1` → **Run with PowerShell**. Or copy `fps-buttons.dll` by hand to:
   `C:\ProgramData\obs-studio\plugins\fps-buttons\bin\64bit\fps-buttons.dll`
3. Restart OBS

To uninstall, delete `C:\ProgramData\obs-studio\plugins\fps-buttons`.

## Compatibility / OBS updates

The plugin is installed in `ProgramData`, not in the OBS program folder, so updating OBS won't delete it.

| OBS update | Still works? |
|---|---|
| Patch release (33.0.x) | Yes |
| Minor/major release using the **same or a newer Qt 6** | Usually yes. The libobs and frontend APIs it uses are stable C APIs |
| OBS ships an **older Qt** than the one the plugin was built against, or moves to Qt 7 | No. OBS will skip loading it; rebuild it |

If the status-bar layout ever changes, the plugin falls back to adding the buttons at the right edge of the status bar instead of failing.

Built and tested on OBS **33.0.3** (Qt 6.11.1).

## Build from source

Requirements: Windows, Visual Studio 2022 Build Tools (C++ workload), OBS installed.

```powershell
.\fetch-deps.ps1   # OBS source + OBS's prebuilt Qt6, matched to the installed OBS version
.\build.ps1        # -> build\fps-buttons.dll
.\install.ps1      # waits for OBS to close, then copies the DLL
```

`build.ps1` calls `cl` directly. There's no CMake, and no full OBS build is needed: the import libraries for `obs.dll` and `obs-frontend-api.dll` are generated from your installed OBS.

## License

GPL-2.0 (same as OBS Studio).
