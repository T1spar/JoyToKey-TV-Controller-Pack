# JoyToKey TV Controller Pack

Use a game controller as a Windows TV remote, while still letting Steam games and controller-native apps receive normal controller input.

This pack is meant for a Windows PC connected to a TV. It starts JoyToKey with elevated privileges, installs desktop and fullscreen profiles, and runs a small auto-switcher that changes profiles based on the foreground app.

## Features

- Desktop mode: use the controller as a mouse, keyboard, scroll wheel, browser remote, and Windows shortcut remote.
- Steam Big Picture / Kodi mode: keep native controller input, with Share/View mapped to `Win+D` as an escape-to-desktop shortcut.
- Steam game mode: games launched from Steam library folders use a blank JoyToKey profile, so all controller buttons stay available to the game.
- Controller modes: supports PS-style, Xbox/XInput, and generic `Wireless Controller` devices.
- Auto-switching: watches the foreground fullscreen window and switches JoyToKey profiles automatically.
- Auto-start: creates a Windows scheduled task that starts JoyToKey at login with highest privileges.

## Requirements

- Windows 10 or Windows 11.
- JoyToKey installed separately.
- A controller visible in JoyToKey.
- PowerShell and Windows Task Scheduler, both included with Windows.

JoyToKey itself is not included in this repository.

Recommended JoyToKey install path:

```text
C:\Program Files (x86)\JoyToKey\JoyToKey.exe
```

## Quick Start

1. Install JoyToKey.
2. Download or clone this repository.
3. Run:

```bat
Install.cmd
```

4. Choose a controller mode:

```text
1. Auto-detect connected controller
2. PS / DualSense / DualShock
3. Xbox / XInput
4. Generic / Wireless Controller using PS layout
```

5. Accept the administrator prompt.
6. When asked for paths, press Enter to accept the detected defaults, or paste your own JoyToKey config folder and JoyToKey.exe path.

After installation, run this to start or restart the setup immediately:

```bat
RunNow.cmd
```

The setup will also start automatically when this Windows user logs in.

## Behavior

| Situation | JoyToKey profile | Controller behavior |
| --- | --- | --- |
| Windows desktop, browser, video sites | `DesktopMouse-*` | Controller acts as mouse/keyboard remote |
| Steam Big Picture fullscreen | `NativeController-*` | App gets controller input; Share/View sends `Win+D` |
| Kodi fullscreen | `NativeController-*` | App gets controller input; Share/View sends `Win+D` |
| Steam game from `steamapps\common` | `SteamGameController-*` | Blank JoyToKey profile; game gets the controller directly |
| Leaving fullscreen | `DesktopMouse-*` | Controller returns to desktop mouse/keyboard mode |

The `*` suffix is selected automatically:

```text
DesktopMouse-PS
DesktopMouse-Xbox
NativeController-PS
NativeController-Xbox
SteamGameController-PS
SteamGameController-Xbox
```

## Desktop Controls

Button numbers can vary by controller and driver. If a mapping is wrong, open JoyToKey and press the controller button; JoyToKey highlights the actual row.

### Shared Desktop Controls

- Left stick: mouse movement
- Right stick vertical axis: mouse wheel
- D-pad: arrow keys
- Held D-pad: repeated arrow keys
- Share/View: `Win+Tab`
- Mute button mapping where available

### PS / Generic Layout

- Button01: Esc
- Button02: left click
- Button03: right click
- Button07 / L2: Esc
- Button09 / Share: `Win+Tab`
- Button10 / Options: `Win+H`
- Button14 / Touch Bar: `Ctrl+L`

### Xbox Layout

- Button01 / A: left click
- Button02 / B: right click
- Button03 / X: Esc
- Button05 / LB: browser back
- Button06 / RB: browser forward
- Button07 / View: `Win+Tab`
- Button08 / Menu: `Win+H`
- Button09 / L-stick: `Ctrl+W`
- Button10 / R-stick: `F5`
- Button11 / LT: Esc
- Button12 / RT: Enter

The Xbox Guide button is intentionally not mapped. Windows already uses it for Game Bar / Controller Bar behavior, and remapping it can cause double actions.

## Fullscreen Controls

### Steam Big Picture And Kodi

`NativeController-*` is used for Steam Big Picture, Kodi, and other fullscreen TV apps listed in `config\apps.json`.

It keeps one escape shortcut:

- PS / generic Share: `Win+D`
- Xbox View: `Win+D`

This lets you show the Windows desktop from a fullscreen TV interface.

### Steam Games

`SteamGameController-*` is used for fullscreen Steam games whose executable path contains:

```text
steamapps\common
```

These profiles are intentionally blank. JoyToKey still sees the controller, but it sends no keyboard or mouse actions, so the game can use every controller button normally.

To return to desktop mouse mode, exit the game first. The auto-switcher will then move back to Steam Big Picture or the Windows desktop profile depending on the foreground window.

## Controller Mode Commands

After installation, these commands change controller mode without reinstalling:

```bat
commands\Use-Auto.cmd
commands\Use-PS.cmd
commands\Use-Xbox.cmd
commands\Use-Generic.cmd
```

Auto-detect checks Windows device names for Xbox/XInput, PlayStation/DualSense/DualShock, and generic game-controller devices.

Generic devices, including many devices shown as `Wireless Controller`, use the PS layout because they often expose DS-style JoyToKey button numbers. Some generic controllers appear as multiple JoyToKey joystick entries; these profiles include mappings for both `Joystick 1` and `Joystick 2`.

## Add Fullscreen Apps

Edit:

```text
config\apps.json
```

After installation, edit the active copy in your JoyToKey config folder:

```text
%USERPROFILE%\Documents\JoyToKey\apps.json
```

Default rules:

```json
[
  {
    "name": "Steam Big Picture",
    "profile": "NativeController",
    "processNames": ["steam.exe", "steamwebhelper.exe"],
    "pathPrefixes": [],
    "fullscreenOnly": true
  },
  {
    "name": "Kodi",
    "profile": "NativeController",
    "processNames": ["kodi.exe"],
    "pathPrefixes": [],
    "fullscreenOnly": true
  }
]
```

Rule fields:

- `name`: description for humans.
- `profile`: base JoyToKey profile name. The auto-switcher adds `-PS` or `-Xbox`.
- `processNames`: executable names to match.
- `pathPrefixes`: optional folder restrictions.
- `fullscreenOnly`: switch only when the app is fullscreen.

Example:

```json
{
  "name": "Example TV App",
  "profile": "NativeController",
  "processNames": ["example.exe"],
  "pathPrefixes": [],
  "fullscreenOnly": true
}
```

After editing, restart the auto-switcher:

```bat
RunNow.cmd
```

## Install Details

The installer copies profiles and scripts into the JoyToKey config folder you choose, usually:

```text
%USERPROFILE%\Documents\JoyToKey
```

It also creates this scheduled task:

```text
JoyToKey TV Controller Auto Switch
```

The task runs with highest privileges. This matters because JoyToKey can lose control over Windows system surfaces, Task View, and elevated windows when started as a normal user process.

The installer writes:

- `JoyToKeyPath.txt`: remembers the JoyToKey.exe path.
- `ControllerOverride.txt`: only present when PS/Xbox/generic mode is forced.
- `apps.json`: active fullscreen app rules.

## Remove Auto-Start

Run:

```bat
Uninstall.cmd
```

This removes the scheduled task only. It does not delete JoyToKey or your JoyToKey config files.

## Troubleshooting

### JoyToKey Sees The Controller But The Mouse Does Not Move

Check which profile is active. If the active profile is `NativeController-*` or `SteamGameController-*`, JoyToKey is intentionally not acting like a mouse.

Run:

```bat
RunNow.cmd
```

If that does not help, open:

```text
%USERPROFILE%\Documents\JoyToKey\JoyToKey.log
```

Look for profile changes such as `DesktopMouse-Xbox`, `NativeController-Xbox`, or `SteamGameController-Xbox`.

### Steam Big Picture Shows Mouse Movement

Steam Big Picture fullscreen should use `NativeController-*`, not `DesktopMouse-*`. Run `RunNow.cmd` to restart the auto-switcher. If it still happens, check whether Steam is actually fullscreen.

### Steam Games Still Trigger Keyboard Shortcuts

Steam game auto-detection only applies when the foreground fullscreen game executable path contains:

```text
steamapps\common
```

Non-Steam games, external launchers, and games outside Steam library folders may need their own rule or a custom profile.

### JoyToKey Cannot Control UAC Prompts

Windows UAC prompts can appear on the secure desktop. JoyToKey may not be able to control those prompts even when running as administrator. This is a Windows security boundary.

### JoyToKey Loses Control After Task View

Make sure JoyToKey is started by this pack, not by launching JoyToKey.exe manually.

A healthy log should contain:

```text
Application is running with administrator privileges
```

If it says standard user privileges, stop JoyToKey and run:

```bat
RunNow.cmd
```

## Repository Contents

```text
Install.cmd                         Main interactive installer
RunNow.cmd                          Start/restart the installed scheduled task
Uninstall.cmd                       Remove the scheduled task
commands/*.cmd                      Optional install and controller-mode shortcuts
config/apps.json                    Fullscreen app rules
docs/STRUCTURE.md                   Directory guide for contributors
profiles/ps/*.cfg                   PS/generic JoyToKey profiles
profiles/xbox/*.cfg                 Xbox JoyToKey profiles
scripts/*.ps1                       Installer, launcher, and auto-switcher scripts
```

## Notes For Publishing

Do not commit local generated files such as:

- `logs/`
- `JoyToKeyPath.txt`
- `ControllerOverride.txt`
- personal JoyToKey logs or backups

They are already listed in `.gitignore`.

## License

MIT License. See `LICENSE`.
