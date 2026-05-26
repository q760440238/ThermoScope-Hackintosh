import Foundation

enum TemperatureUnit: String, CaseIterable, Identifiable {
    case celsius
    case fahrenheit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .celsius: return "C"
        case .fahrenheit: return "F"
        }
    }

    var symbol: String {
        switch self {
        case .celsius: return "C"
        case .fahrenheit: return "F"
        }
    }

    func convert(_ celsius: Double) -> Double {
        switch self {
        case .celsius:
            return celsius
        case .fahrenheit:
            return celsius * 9 / 5 + 32
        }
    }

    func formatted(_ celsius: Double?, precision: Int = 0) -> String {
        guard let celsius else { return "--" }
        let value = convert(celsius)
        return String(format: "%.\(precision)f°%@", value, symbol)
    }
}

enum MenuMetric: String, CaseIterable, Identifiable {
    case overall
    case cpu
    case gpu
    case storage
    case battery

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overall: return "总体"
        case .cpu: return "CPU"
        case .gpu: return "GPU"
        case .storage: return "硬盘"
        case .battery: return "电池"
        }
    }
}

enum SensorGroup: String, CaseIterable, Comparable, Identifiable {
    case cpu
    case gpu
    case storage
    case battery
    case memory
    case board
    case wireless
    case power
    case ambient
    case unknown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cpu: return "CPU"
        case .gpu: return "GPU"
        case .storage: return "硬盘"
        case .battery: return "电池"
        case .memory: return "内存"
        case .board: return "主板"
        case .wireless: return "无线"
        case .power: return "电源"
        case .ambient: return "环境"
        case .unknown: return "其它"
        }
    }

    var symbolName: String {
        switch self {
        case .cpu: return "cpu"
        case .gpu: return "display"
        case .storage: return "internaldrive"
        case .battery: return "battery.75percent"
        case .memory: return "memorychip"
        case .board: return "square.grid.3x3"
        case .wireless: return "wifi"
        case .power: return "bolt"
        case .ambient: return "thermometer.medium"
        case .unknown: return "dot.radiowaves.left.and.right"
        }
    }

    var sortIndex: Int {
        switch self {
        case .cpu: return 0
        case .gpu: return 1
        case .storage: return 2
        case .battery: return 3
        case .memory: return 4
        case .board: return 5
        case .wireless: return 6
        case .power: return 7
        case .ambient: return 8
        case .unknown: return 9
        }
    }

    static func < (lhs: SensorGroup, rhs: SensorGroup) -> Bool {
        lhs.sortIndex < rhs.sortIndex
    }
}

enum ThermalState: String {
    case unavailable
    case cool
    case normal
    case warm
    case hot
    case critical

    var title: String {
        switch self {
        case .unavailable: return "无数据"
        case .cool: return "偏低"
        case .normal: return "正常"
        case .warm: return "偏热"
        case .hot: return "高温"
        case .critical: return "临界"
        }
    }

    var symbolName: String {
        switch self {
        case .unavailable: return "exclamationmark.triangle"
        case .cool: return "snowflake"
        case .normal: return "checkmark.circle"
        case .warm: return "thermometer.medium"
        case .hot: return "flame"
        case .critical: return "exclamationmark.octagon"
        }
    }

    static func from(celsius: Double?, warning: Double? = nil, critical: Double? = nil) -> ThermalState {
        guard let celsius else { return .unavailable }
        if let critical, celsius >= critical {
            return .critical
        }
        if let warning, celsius >= warning {
            return .hot
        }
        switch celsius {
        case ..<35: return .cool
        case ..<72: return .normal
        case ..<86: return .warm
        case ..<96: return .hot
        default: return .critical
        }
    }
}

struct TemperatureSensor: Identifiable, Hashable {
    let id: String
    let key: String
    let name: String
    let group: SensorGroup
    let celsius: Double
    let dataType: String
    let source: String
    let detail: String?
    let warningThreshold: Double?
    let criticalThreshold: Double?
    let updatedAt: Date

    init(
        id: String,
        key: String,
        name: String,
        group: SensorGroup,
        celsius: Double,
        dataType: String,
        source: String = "AppleSMC",
        detail: String? = nil,
        warningThreshold: Double? = nil,
        criticalThreshold: Double? = nil,
        updatedAt: Date
    ) {
        self.id = id
        self.key = key
        self.name = name
        self.group = group
        self.celsius = celsius
        self.dataType = dataType
        self.source = source
        self.detail = detail
        self.warningThreshold = warningThreshold
        self.criticalThreshold = criticalThreshold
        self.updatedAt = updatedAt
    }

    var state: ThermalState {
        ThermalState.from(celsius: celsius, warning: warningThreshold, critical: criticalThreshold)
    }
}

struct FanSensor: Identifiable, Hashable {
    let id: String
    let name: String
    let rpm: Double
    let minimumRPM: Double?
    let maximumRPM: Double?

    var loadFraction: Double? {
        guard let minimumRPM, let maximumRPM, maximumRPM > minimumRPM else { return nil }
        return max(0, min(1, (rpm - minimumRPM) / (maximumRPM - minimumRPM)))
    }
}

struct ThermalHistoryPoint: Identifiable {
    let id = UUID()
    let date: Date
    let overall: Double?
    let cpu: Double?
    let gpu: Double?
    let storage: Double?
    let battery: Double?
}

struct TopCPUProcess: Identifiable, Hashable {
    let id: Int
    let pid: Int
    let name: String
    let cpuPercent: Double
}

struct SystemThermalMetrics: Hashable {
    let schedulerLimit: Int?
    let speedLimit: Int?
    let availableCPUs: Int?
    let thermalWarningRecorded: Bool?
    let performanceWarningRecorded: Bool?
    let updatedAt: Date

    static let empty = SystemThermalMetrics(
        schedulerLimit: nil,
        speedLimit: nil,
        availableCPUs: nil,
        thermalWarningRecorded: nil,
        performanceWarningRecorded: nil,
        updatedAt: .distantPast
    )

    var isLimited: Bool {
        (schedulerLimit.map { $0 < 100 } ?? false) ||
        (speedLimit.map { $0 < 100 } ?? false)
    }

    var summary: String {
        let scheduler = schedulerLimit.map { "\($0)%" } ?? "--"
        let speed = speedLimit.map { "\($0)%" } ?? "--"
        let cpus = availableCPUs.map(String.init) ?? "--"
        return "调度 \(scheduler) · 频率 \(speed) · 可用核心 \(cpus)"
    }
}

struct ThermalSnapshot {
    let sensors: [TemperatureSensor]
    let fans: [FanSensor]
    let thermalMetrics: SystemThermalMetrics
    let topProcesses: [TopCPUProcess]
    let providerMessages: [String]
    let updatedAt: Date

    static let empty = ThermalSnapshot(
        sensors: [],
        fans: [],
        thermalMetrics: .empty,
        topProcesses: [],
        providerMessages: [],
        updatedAt: .distantPast
    )

    var isEmpty: Bool {
        sensors.isEmpty && fans.isEmpty
    }

    var maxTemperature: Double? {
        sensors.map(\.celsius).max()
    }

    var averageTemperature: Double? {
        guard !sensors.isEmpty else { return nil }
        return sensors.map(\.celsius).reduce(0, +) / Double(sensors.count)
    }

    var cpuTemperature: Double? {
        maxTemperature(in: .cpu)
    }

    var gpuTemperature: Double? {
        maxTemperature(in: .gpu)
    }

    var storageTemperature: Double? {
        maxTemperature(in: .storage)
    }

    var batteryTemperature: Double? {
        maxTemperature(in: .battery)
    }

    var state: ThermalState {
        ThermalState.from(celsius: maxTemperature)
    }

    var groupedSensors: [(group: SensorGroup, sensors: [TemperatureSensor])] {
        Dictionary(grouping: sensors, by: \.group)
            .map { (group: $0.key, sensors: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.group < $1.group }
    }

    func temperature(for metric: MenuMetric) -> Double? {
        switch metric {
        case .overall: return maxTemperature
        case .cpu: return cpuTemperature
        case .gpu: return gpuTemperature
        case .storage: return storageTemperature
        case .battery: return batteryTemperature
        }
    }

    func maxTemperature(in group: SensorGroup) -> Double? {
        sensors.filter { $0.group == group }.map(\.celsius).max()
    }

    func averageTemperature(in group: SensorGroup) -> Double? {
        let values = sensors.filter { $0.group == group }.map(\.celsius)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    func sourceSummary() -> String {
        let sources = Set(sensors.map(\.source)).sorted()
        return sources.isEmpty ? "无来源" : sources.joined(separator: " + ")
    }

    var hottestSensors: [TemperatureSensor] {
        Array(sensors.sorted { $0.celsius > $1.celsius }.prefix(5))
    }
}
