# ThermoScope Hackintosh 1.0.0

Initial open-source release.

## Highlights

- Native macOS menu bar thermal monitor.
- AppleSMC temperature discovery for Hackintosh/Intel systems.
- SMART/NVMe storage temperatures through `smartctl`.
- System thermal throttling status through `pmset -g therm`.
- High CPU process list for identifying heat sources.
- Cooling recommendations based on CPU, storage, battery, throttling, and load.
- Local-only privacy model with no analytics and no network telemetry.

## Known Limits

- Hackintosh only.
- Sensor names and availability depend on the user's ACPI/SMBIOS/kext configuration.
- Fan telemetry may report unavailable when AppleSMC returns `FNum = 0`.
- The app is ad-hoc signed and not notarized.
