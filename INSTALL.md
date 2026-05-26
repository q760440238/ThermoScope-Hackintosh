# Install / 安装

ThermoScope is distributed as an unsigned local-trust DMG.  
ThermoScope 以未 notarize 的本地信任 DMG 形式发布。

## DMG Location / DMG 位置

GitHub Release download:  
GitHub Release 下载地址：

https://github.com/q760440238/ThermoScope-Hackintosh/releases/tag/v1.0.0

Local DMG path in this workspace:  
当前工作区本地 DMG 路径：

```text
/Users/kylin/Documents/GitHub/jieji/dist/ThermoScope-Hackintosh-1.0.0.dmg
```

Repository-relative path:  
仓库相对路径：

```text
dist/ThermoScope-Hackintosh-1.0.0.dmg
```

## Install From DMG / 从 DMG 安装

1. Open `ThermoScope-Hackintosh-1.0.0.dmg`.  
   打开 `ThermoScope-Hackintosh-1.0.0.dmg`。
2. Drag `ThermoScope.app` to `Applications`.  
   将 `ThermoScope.app` 拖到 `Applications`。
3. Open the app from `Applications`.  
   从 `Applications` 打开应用。
4. If macOS blocks it, go to System Settings -> Privacy & Security and choose Open Anyway.  
   如果 macOS 阻止启动，进入系统设置 -> 隐私与安全性，选择仍要打开。

You can also right-click `ThermoScope.app` and choose Open.  
也可以右键 `ThermoScope.app`，选择打开。

## Support Scope / 支持范围

This build only supports Hackintosh-style Intel macOS systems where AppleSMC-compatible temperature keys are exposed. It is not designed for genuine Apple Silicon Macs.  
此版本仅支持暴露了 AppleSMC 兼容温度键的 Intel 黑苹果系统，不面向真正的 Apple Silicon Mac。

## Local Diagnostics / 本地诊断

```bash
/Applications/ThermoScope.app/Contents/MacOS/ThermoScope --dump-sensors
```

Storage temperatures require `smartctl` from smartmontools:  
读取硬盘温度需要 smartmontools 提供的 `smartctl`：

```bash
brew install smartmontools
```
