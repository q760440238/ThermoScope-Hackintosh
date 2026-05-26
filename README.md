# ThermoScope Hackintosh / 黑苹果温度监控

Native macOS menu bar thermal monitor for **Hackintosh Intel systems only**.  
原生 macOS 菜单栏温度监控工具，**仅支持黑苹果 Intel / AppleSMC 环境**。

ThermoScope reads local AppleSMC temperature keys, SMART/NVMe storage temperatures, macOS thermal throttle state, and high CPU processes, then turns that data into practical cooling recommendations. It is designed for Hackintosh setups where AppleSMC-compatible telemetry is exposed by the user's ACPI/SMBIOS/kext configuration.

ThermoScope 会读取本机 AppleSMC 温度键、SMART/NVMe 硬盘温度、macOS 热限制状态和高 CPU 进程，并给出可操作的降温建议。它面向黑苹果环境，传感器是否可用取决于你的 ACPI、SMBIOS、VirtualSMC/FakeSMC、NVMe 控制器和 macOS 版本。

> Not for genuine Apple Silicon Macs. Not a fan controller. No cloud, no analytics, no telemetry upload.  
> 不支持真正的 Apple Silicon Mac。它不是风扇控制器。无云端、无统计、不会上传任何遥测数据。

## Download / 下载

GitHub Release DMG:  
GitHub Release 安装包：

https://github.com/q760440238/ThermoScope-Hackintosh/releases/tag/v1.0.0

Local DMG path after building this repository:  
本仓库本地构建后的 DMG 位置：

```text
/Users/kylin/Documents/GitHub/jieji/dist/ThermoScope-Hackintosh-1.0.0.dmg
```

Repository-relative DMG path:  
仓库相对路径：

```text
dist/ThermoScope-Hackintosh-1.0.0.dmg
```

## Screenshots / 截图

| Overview / 总览 | Cooling Advice / 降温建议 |
| --- | --- |
| ![Dashboard overview](docs/screenshots/01-dashboard-overview.png) | ![Cooling advice](docs/screenshots/02-cooling-advice.png) |

| CPU Sensors / CPU 传感器 | Storage SMART / 硬盘 SMART |
| --- | --- |
| ![CPU sensors](docs/screenshots/03-cpu-sensors.png) | ![Storage SMART](docs/screenshots/04-storage-smart.png) |

| System Thermal / 系统热状态 | Heat Sources / 热负载来源 |
| --- | --- |
| ![System thermal state](docs/screenshots/05-system-thermal.png) | ![Process heat sources](docs/screenshots/06-process-heat.png) |

| All Sensors / 全部传感器 | Local Trust Install / 本地信任安装 |
| --- | --- |
| ![All sensors](docs/screenshots/07-all-sensors.png) | ![Local trust install](docs/screenshots/08-install-trust.png) |

## Features / 功能

- AppleSMC temperature discovery for Hackintosh/Intel systems.  
  自动发现黑苹果 / Intel 系统暴露的 AppleSMC 温度键。
- CPU core, CPU proximity, CPU PECI, board, and other exposed SMC temperature keys.  
  支持 CPU 核心、CPU Proximity、CPU PECI、主板以及其它已暴露的 SMC 温度。
- SMART/NVMe SSD temperature through `smartctl`.  
  通过 `smartctl` 读取 SMART/NVMe SSD 温度。
- Drive-specific warning and critical thresholds when reported by SMART.  
  如果硬盘报告了警戒/临界阈值，界面会按硬盘自己的阈值判断。
- macOS thermal throttle context from `pmset -g therm`.  
  通过 `pmset -g therm` 读取 macOS 热限制状态。
- High CPU process list to explain heat sources like IDEs, browsers, simulators, remote desktop, or WindowServer.  
  列出高 CPU 进程，帮助定位 IDE、浏览器、模拟器、远程桌面、WindowServer 等热源。
- Cooling recommendations based on current temperature, storage heat, process load, and system throttling.  
  根据 CPU、硬盘、电池、进程负载和系统限频状态给出降温建议。
- Local-only privacy model.  
  完全本地运行的隐私模型。

## Install / 安装

Download the DMG from GitHub Release, or build it locally:  
从 GitHub Release 下载 DMG，或本地构建：

```bash
./Scripts/package-dmg.sh
open ./dist/ThermoScope-Hackintosh-1.0.0.dmg
```

Then drag `ThermoScope.app` to `Applications`.  
然后把 `ThermoScope.app` 拖到 `Applications`。

This build is ad-hoc signed and not Apple-notarized. On first launch, macOS may block it. Use either:  
此版本是本地 ad-hoc 签名，未经过 Apple notarization。首次启动时 macOS 可能会拦截，可使用以下方式：

- Right-click `ThermoScope.app` -> Open.  
  右键 `ThermoScope.app` -> 打开。
- System Settings -> Privacy & Security -> Open Anyway.  
  系统设置 -> 隐私与安全性 -> 仍要打开。

That local trust approval is enough to run the app.  
完成本地信任后即可使用。

## Requirements / 运行要求

- macOS 13 or newer.  
  macOS 13 或更高版本。
- Intel Hackintosh with AppleSMC-compatible sensor keys.  
  支持 AppleSMC 传感器键的 Intel 黑苹果。
- `smartctl` for storage temperatures.  
  读取硬盘温度需要 `smartctl`。

```bash
brew install smartmontools
```

The app still runs without `smartctl`; storage temperature will be shown as unavailable.  
没有安装 `smartctl` 时 App 仍可运行，但硬盘温度会显示为不可用。

## Diagnostics / 诊断

Run full local diagnostics:  
运行完整本地诊断：

```bash
./dist/ThermoScope.app/Contents/MacOS/ThermoScope --dump-sensors
```

Inspect one SMC key:  
检查单个 SMC key：

```bash
./dist/ThermoScope.app/Contents/MacOS/ThermoScope --dump-key TC0P
```

## Build From Source / 从源码构建

```bash
swift build
./Scripts/build-app.sh
open ./dist/ThermoScope.app
```

Generate screenshots:  
生成截图：

```bash
./Scripts/export-screenshots.sh
```

Create release DMG:  
生成发布 DMG：

```bash
./Scripts/package-dmg.sh
```

The generated DMG will be here:  
生成后的 DMG 位于：

```text
dist/ThermoScope-Hackintosh-1.0.0.dmg
```

## Privacy / 隐私

ThermoScope is local-only. It does not collect analytics, does not require an account, and does not send sensor data, process names, hardware data, or diagnostics to any server. See [PRIVACY.md](PRIVACY.md).

ThermoScope 完全本地运行，不收集统计数据，不需要账号，也不会把传感器数据、进程名称、硬件信息或诊断结果发送到任何服务器。详见 [PRIVACY.md](PRIVACY.md)。

## Known Limits / 已知限制

- Hackintosh only.  
  仅支持黑苹果。
- Sensor availability depends on SMBIOS, ACPI patches, VirtualSMC/FakeSMC configuration, NVMe controller, and macOS version.  
  传感器可用性取决于 SMBIOS、ACPI 补丁、VirtualSMC/FakeSMC 配置、NVMe 控制器和 macOS 版本。
- AppleSMC keys are private and vary by machine.  
  AppleSMC key 是私有接口，不同机器差异很大。
- Fan telemetry may be unavailable when AppleSMC reports `FNum = 0`.  
  当 AppleSMC 返回 `FNum = 0` 时，风扇转速会显示为不可用。
- The release DMG is locally signed but not Apple-notarized.  
  发布 DMG 为本地签名，未经过 Apple notarization。

## License / 许可证

MIT. See [LICENSE](LICENSE).  
MIT 许可证，详见 [LICENSE](LICENSE)。
