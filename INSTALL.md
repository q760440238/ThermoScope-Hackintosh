# Install

ThermoScope is distributed as an unsigned local-trust DMG.

## Install From DMG

1. Open `ThermoScope-Hackintosh-1.0.0.dmg`.
2. Drag `ThermoScope.app` to `Applications`.
3. Open the app from `Applications`.
4. If macOS blocks it, go to System Settings -> Privacy & Security and choose Open Anyway.

You can also right-click `ThermoScope.app` and choose Open.

## Support Scope

This build only supports Hackintosh-style Intel macOS systems where AppleSMC-compatible temperature keys are exposed. It is not designed for genuine Apple Silicon Macs.

## Local Diagnostics

```bash
/Applications/ThermoScope.app/Contents/MacOS/ThermoScope --dump-sensors
```

Storage temperatures require `smartctl` from smartmontools:

```bash
brew install smartmontools
```
