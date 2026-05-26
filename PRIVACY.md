# Privacy

ThermoScope is a local-only macOS utility.

- It does not collect analytics.
- It does not send sensor data, hardware data, process names, or diagnostics to any server.
- It does not require a user account.
- It reads local AppleSMC, SMART, IOKit, `pmset`, and `ps` data only to display thermal status on the same Mac.
- The unsigned DMG build is distributed as a local trust build. macOS may ask you to approve opening it in Privacy & Security.

Because the app is designed for Hackintosh systems, sensor availability varies by SMBIOS, ACPI, kext configuration, NVMe controller, and macOS version.
