# ThermoScope Hackintosh

Native macOS menu bar thermal monitor for **Hackintosh Intel systems only**.

ThermoScope reads local AppleSMC temperature keys, SMART/NVMe storage temperatures, macOS thermal throttle state, and high CPU processes, then turns that data into practical cooling recommendations. It is designed for Hackintosh setups where AppleSMC-compatible telemetry is exposed by the user's ACPI/SMBIOS/kext configuration.

> Not for genuine Apple Silicon Macs. Not a fan controller. No cloud, no analytics, no telemetry upload.

## Screenshots

| Overview | Cooling Advice |
| --- | --- |
| ![Dashboard overview](docs/screenshots/01-dashboard-overview.png) | ![Cooling advice](docs/screenshots/02-cooling-advice.png) |

| CPU Sensors | Storage SMART |
| --- | --- |
| ![CPU sensors](docs/screenshots/03-cpu-sensors.png) | ![Storage SMART](docs/screenshots/04-storage-smart.png) |

| System Thermal | Heat Sources |
| --- | --- |
| ![System thermal state](docs/screenshots/05-system-thermal.png) | ![Process heat sources](docs/screenshots/06-process-heat.png) |

| All Sensors | Local Trust Install |
| --- | --- |
| ![All sensors](docs/screenshots/07-all-sensors.png) | ![Local trust install](docs/screenshots/08-install-trust.png) |

## Features

- AppleSMC temperature discovery for Hackintosh/Intel systems.
- CPU core, CPU proximity, CPU PECI, board, and other exposed SMC temperature keys.
- SMART/NVMe SSD temperature through `smartctl`.
- Drive-specific warning and critical thresholds when reported by SMART.
- macOS thermal throttle context from `pmset -g therm`.
- High CPU process list to explain heat sources like IDEs, browsers, simulators, remote desktop, or WindowServer.
- Cooling recommendations based on current temperature, storage heat, process load, and system throttling.
- Local-only privacy model.

## Install

Download or build the DMG:

```bash
./Scripts/package-dmg.sh
open ./dist/ThermoScope-Hackintosh-1.0.0.dmg
```

Drag `ThermoScope.app` to `Applications`.

This build is ad-hoc signed and not notarized. On first launch, macOS may block it. Use either:

- Right-click `ThermoScope.app` -> Open.
- System Settings -> Privacy & Security -> Open Anyway.

That local trust approval is enough to run the app.

## Requirements

- macOS 13 or newer.
- Intel Hackintosh with AppleSMC-compatible sensor keys.
- `smartctl` for storage temperatures:

```bash
brew install smartmontools
```

The app still runs without `smartctl`; storage temperature will be shown as unavailable.

## Diagnostics

Run full local diagnostics:

```bash
./dist/ThermoScope.app/Contents/MacOS/ThermoScope --dump-sensors
```

Inspect one SMC key:

```bash
./dist/ThermoScope.app/Contents/MacOS/ThermoScope --dump-key TC0P
```

## Build From Source

```bash
swift build
./Scripts/build-app.sh
open ./dist/ThermoScope.app
```

Generate screenshots:

```bash
./Scripts/export-screenshots.sh
```

Create release DMG:

```bash
./Scripts/package-dmg.sh
```

## Privacy

ThermoScope is local-only. It does not collect analytics, does not require an account, and does not send sensor data, process names, hardware data, or diagnostics to any server. See [PRIVACY.md](PRIVACY.md).

## Known Limits

- Hackintosh only.
- Sensor availability depends on SMBIOS, ACPI patches, VirtualSMC/FakeSMC configuration, NVMe controller, and macOS version.
- AppleSMC keys are private and vary by machine.
- Fan telemetry may be unavailable when AppleSMC reports `FNum = 0`.
- The release DMG is locally signed but not Apple-notarized.

## License

MIT. See [LICENSE](LICENSE).
