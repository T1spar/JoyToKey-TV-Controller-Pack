# Project Structure

This repository keeps user-facing commands near the top and implementation files in dedicated folders.

```text
.
|-- Install.cmd
|-- RunNow.cmd
|-- Uninstall.cmd
|-- README.md
|-- commands/
|-- config/
|-- docs/
|-- profiles/
|-- scripts/
`-- logs/                Generated locally, ignored by git
```

## Root Commands

- `Install.cmd`: main installer. Most users should start here.
- `RunNow.cmd`: starts or restarts the installed scheduled task.
- `Uninstall.cmd`: removes the scheduled task.

## commands/

Optional convenience commands:

- `Install-PS-DualSense.cmd`: install and force PS mode.
- `Install-Xbox.cmd`: install and force Xbox mode.
- `Use-Auto.cmd`: return to automatic controller detection.
- `Use-PS.cmd`: force PS mode.
- `Use-Xbox.cmd`: force Xbox mode.
- `Use-Generic.cmd`: force generic controller mode using the PS layout.

## config/

- `apps.json`: fullscreen app rules used by the auto-switcher.

## profiles/

JoyToKey profile templates copied into the user's JoyToKey config folder during installation.

- `profiles/ps/`: PS and generic controller profiles.
- `profiles/xbox/`: Xbox/XInput profiles.

Each controller type has:

- `DesktopMouse.cfg`: desktop mouse/keyboard mode.
- `NativeController.cfg`: Steam Big Picture / Kodi mode with `Win+D` escape.
- `SteamGameController.cfg`: blank Steam game mode.

## scripts/

PowerShell implementation files:

- `Install.ps1`: installer and scheduled task setup.
- `StartJoyToKeyAll.ps1`: starts JoyToKey and the auto-switcher.
- `AutoSwitchJoyToKey.ps1`: watches the foreground window and switches profiles.
- `SetControllerMode.ps1`: changes the controller mode override.

## logs/

Generated locally by the installer. This folder is ignored by git.
