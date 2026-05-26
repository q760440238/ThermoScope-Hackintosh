import Foundation

enum RecommendationLevel: Int, Comparable {
    case info
    case notice
    case warning
    case critical

    static func < (lhs: RecommendationLevel, rhs: RecommendationLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .info: return "信息"
        case .notice: return "建议"
        case .warning: return "警告"
        case .critical: return "紧急"
        }
    }

    var symbolName: String {
        switch self {
        case .info: return "info.circle"
        case .notice: return "lightbulb"
        case .warning: return "exclamationmark.triangle"
        case .critical: return "exclamationmark.octagon"
        }
    }
}

struct CoolingRecommendation: Identifiable {
    let id: String
    let level: RecommendationLevel
    let title: String
    let detail: String
    let action: String
}

enum ThermalAdvisor {
    static func recommendations(snapshot: ThermalSnapshot, history: [ThermalHistoryPoint]) -> [CoolingRecommendation] {
        var items: [CoolingRecommendation] = []

        if snapshot.sensors.isEmpty {
            items.append(CoolingRecommendation(
                id: "no-sensors",
                level: .warning,
                title: "未读取到温度传感器",
                detail: "当前没有可用温度数据，可能是系统权限、机型限制或传感器接口不可用。",
                action: "先运行诊断命令确认 AppleSMC/SMART 是否能返回数据。"
            ))
            return items
        }

        if let cpu = snapshot.cpuTemperature {
            if cpu >= 96 {
                items.append(CoolingRecommendation(
                    id: "cpu-critical",
                    level: .critical,
                    title: "CPU 已接近临界温度",
                    detail: "CPU 最高温 \(Int(cpu.rounded()))°C，持续运行可能触发明显降频或系统保护。",
                    action: "立即停止编译、渲染、虚拟机或游戏等高负载任务，并让机器空闲 3-5 分钟。"
                ))
            } else if cpu >= 86 {
                items.append(CoolingRecommendation(
                    id: "cpu-hot",
                    level: .warning,
                    title: "CPU 温度偏高",
                    detail: "CPU 最高温 \(Int(cpu.rounded()))°C，已经进入需要干预的高温区间。",
                    action: "关闭不必要的高 CPU 进程，抬高机身后部，确保进出风口无遮挡。"
                ))
            } else if cpu >= 72 {
                items.append(CoolingRecommendation(
                    id: "cpu-warm",
                    level: .notice,
                    title: "CPU 正在升温",
                    detail: "CPU 温度处于 \(Int(cpu.rounded()))°C，短时负载正常，长时间保持需要观察趋势。",
                    action: "避免把机器放在被褥、腿上或封闭支架里，保持桌面硬质平整。"
                ))
            }
        }

        if let storage = snapshot.storageTemperature {
            let hotStorage = snapshot.sensors
                .filter { $0.group == .storage }
                .filter { $0.state == .hot || $0.state == .critical || $0.celsius >= 60 }

            if !hotStorage.isEmpty || storage >= 60 {
                items.append(CoolingRecommendation(
                    id: "storage-hot",
                    level: storage >= 75 ? .critical : .warning,
                    title: "SSD 温度需要关注",
                    detail: "硬盘最高温 \(Int(storage.rounded()))°C，NVMe 长时间高温会降低持续写入速度。",
                    action: "暂停大文件拷贝、索引、下载或虚拟机磁盘写入，让机身底部散热空间更大。"
                ))
            }
        }

        if let battery = snapshot.batteryTemperature, battery >= 40 {
            items.append(CoolingRecommendation(
                id: "battery-hot",
                level: battery >= 48 ? .critical : .warning,
                title: "电池温度偏高",
                detail: "电池包温度 \(Int(battery.rounded()))°C，高温充放电会加速老化。",
                action: "拔掉外接电源或降低负载，避免在高温环境下边充电边重负载使用。"
            ))
        }

        if snapshot.thermalMetrics.isLimited {
            items.append(CoolingRecommendation(
                id: "system-limited",
                level: .critical,
                title: "系统已经触发热限制",
                detail: snapshot.thermalMetrics.summary,
                action: "保存正在进行的工作，降低负载并等待频率限制恢复到 100%。"
            ))
        }

        if let process = snapshot.topProcesses.first, process.cpuPercent >= 80 {
            items.append(CoolingRecommendation(
                id: "process-\(process.pid)",
                level: .warning,
                title: "发现高热负载进程",
                detail: "\(process.name) 正在使用约 \(Int(process.cpuPercent.rounded()))% CPU。",
                action: "确认它是否必须继续运行；如果不是，退出或暂停这个任务会最快降温。"
            ))
        }

        if isRisingFast(history: history) {
            items.append(CoolingRecommendation(
                id: "fast-rise",
                level: .notice,
                title: "温度上升较快",
                detail: "最近采样显示温度仍在快速爬升，当前读数可能还没到峰值。",
                action: "提前降低负载，不要等到系统开始降频后再处理。"
            ))
        }

        if snapshot.fans.isEmpty {
            items.append(CoolingRecommendation(
                id: "fan-missing",
                level: .info,
                title: "未检测到风扇转速",
                detail: "当前 AppleSMC 返回风扇数量为 0，可能是该机型/系统不暴露风扇 telemetry。",
                action: "温度判断仍然有效；需要风扇控制时建议结合 Macs Fan Control 或硬件 BIOS 设置。"
            ))
        }

        for message in snapshot.providerMessages.prefix(2) {
            items.append(CoolingRecommendation(
                id: "provider-\(message.hashValue)",
                level: .info,
                title: "数据源提示",
                detail: message,
                action: "这不会影响已读取到的其它温度。"
            ))
        }

        if items.isEmpty {
            items.append(CoolingRecommendation(
                id: "all-good",
                level: .info,
                title: "温度状态良好",
                detail: "当前 CPU、硬盘和系统热限制均未显示异常。",
                action: "保持通风，继续观察趋势即可。"
            ))
        }

        return items.sorted { lhs, rhs in
            if lhs.level == rhs.level {
                return lhs.title < rhs.title
            }
            return lhs.level > rhs.level
        }
    }

    private static func isRisingFast(history: [ThermalHistoryPoint]) -> Bool {
        guard history.count >= 6,
              let first = history.suffix(6).first?.overall,
              let last = history.suffix(6).last?.overall
        else {
            return false
        }
        return last - first >= 8
    }
}
