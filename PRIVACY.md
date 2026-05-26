# Privacy / 隐私

ThermoScope is a local-only macOS utility.  
ThermoScope 是一个完全本地运行的 macOS 工具。

- It does not collect analytics.  
  不收集统计分析数据。
- It does not send sensor data, hardware data, process names, or diagnostics to any server.  
  不会把传感器数据、硬件信息、进程名称或诊断结果发送到任何服务器。
- It does not require a user account.  
  不需要用户账号。
- It reads local AppleSMC, SMART, IOKit, `pmset`, and `ps` data only to display thermal status on the same Mac.  
  仅读取本机 AppleSMC、SMART、IOKit、`pmset` 和 `ps` 数据，用于在同一台 Mac 上显示热状态。
- The unsigned DMG build is distributed as a local trust build. macOS may ask you to approve opening it in Privacy & Security.  
  未 notarize 的 DMG 以本地信任方式发布，macOS 可能会要求你在隐私与安全性中确认打开。

Because the app is designed for Hackintosh systems, sensor availability varies by SMBIOS, ACPI, kext configuration, NVMe controller, and macOS version.  
由于本应用面向黑苹果系统，传感器可用性会随 SMBIOS、ACPI、kext 配置、NVMe 控制器和 macOS 版本而变化。
