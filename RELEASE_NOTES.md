# ThermoScope Hackintosh 1.0.0

Initial open-source release.  
首个开源版本。

## Highlights / 亮点

- Native macOS menu bar thermal monitor.  
  原生 macOS 菜单栏温度监控。
- AppleSMC temperature discovery for Hackintosh/Intel systems.  
  面向黑苹果 / Intel 系统的 AppleSMC 温度发现。
- SMART/NVMe storage temperatures through `smartctl`.  
  通过 `smartctl` 读取 SMART/NVMe 硬盘温度。
- System thermal throttling status through `pmset -g therm`.  
  通过 `pmset -g therm` 读取系统热限制状态。
- High CPU process list for identifying heat sources.  
  显示高 CPU 进程，帮助定位热源。
- Cooling recommendations based on CPU, storage, battery, throttling, and load.  
  根据 CPU、硬盘、电池、限频和负载生成降温建议。
- Local-only privacy model with no analytics and no network telemetry.  
  完全本地隐私模型，无统计分析，无网络遥测。

## DMG / 安装包

GitHub Release:  
GitHub Release 下载地址：

https://github.com/q760440238/ThermoScope-Hackintosh/releases/tag/v1.0.0

Local build path:  
本地构建路径：

```text
/Users/kylin/Documents/GitHub/jieji/dist/ThermoScope-Hackintosh-1.0.0.dmg
```

## Known Limits / 已知限制

- Hackintosh only.  
  仅支持黑苹果。
- Sensor names and availability depend on the user's ACPI/SMBIOS/kext configuration.  
  传感器名称和可用性取决于用户的 ACPI、SMBIOS 和 kext 配置。
- Fan telemetry may report unavailable when AppleSMC returns `FNum = 0`.  
  当 AppleSMC 返回 `FNum = 0` 时，风扇 telemetry 可能不可用。
- The app is ad-hoc signed and not notarized.  
  App 为 ad-hoc 签名，未经过 Apple notarization。
