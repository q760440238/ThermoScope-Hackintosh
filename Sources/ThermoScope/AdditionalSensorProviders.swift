import Foundation
import IOKit

struct StorageTemperatureProvider {
    func readSensors() throws -> [TemperatureSensor] {
        guard let smartctl = smartctlPath() else {
            throw ProviderError.unavailable("未找到 smartctl，无法读取硬盘 SMART 温度。")
        }

        let disks = physicalInternalDisks()
        guard !disks.isEmpty else { return [] }

        let now = Date()
        return disks.compactMap { disk in
            guard let output = try? run(smartctl, arguments: ["-a", "/dev/\(disk)"]),
                  let temperature = parseTemperature(output),
                  (0...130).contains(temperature)
            else {
                return nil
            }

            let model = parseValue(label: "Model Number", in: output)
                ?? parseValue(label: "Device Model", in: output)
                ?? parseValue(label: "Model Family", in: output)
                ?? disk
            let warning = parseThreshold(label: "Warning  Comp. Temp. Threshold", in: output)
            let critical = parseThreshold(label: "Critical Comp. Temp. Threshold", in: output)
            let health = parseValue(label: "SMART overall-health self-assessment test result", in: output)
            let detail = thresholdDetail(warning: warning, critical: critical, health: health)

            return TemperatureSensor(
                id: "smart-\(disk)",
                key: disk,
                name: model,
                group: .storage,
                celsius: temperature,
                dataType: "SMART",
                source: "smartctl",
                detail: detail,
                warningThreshold: warning,
                criticalThreshold: critical,
                updatedAt: now
            )
        }
    }

    private func smartctlPath() -> String? {
        ["/usr/local/bin/smartctl", "/opt/homebrew/sbin/smartctl", "/opt/homebrew/bin/smartctl", "/usr/sbin/smartctl"]
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    private func physicalInternalDisks() -> [String] {
        guard let output = try? run("/usr/sbin/diskutil", arguments: ["list"]) else {
            return []
        }

        return output
            .split(separator: "\n")
            .compactMap { line -> String? in
                guard line.contains("(internal, physical)") else { return nil }
                return line.split(separator: " ").first.map { String($0.dropFirst(5)) }
            }
    }

    private func parseTemperature(_ output: String) -> Double? {
        for line in output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("Temperature:") {
                return firstNumber(in: trimmed)
            }
            if trimmed.hasPrefix("Current Drive Temperature:") {
                return firstNumber(in: trimmed)
            }
            if trimmed.contains("Temperature_Celsius") || trimmed.contains("Temperature_Internal") {
                let numbers = allNumbers(in: trimmed)
                if let last = numbers.last {
                    return last
                }
            }
        }
        return nil
    }

    private func parseThreshold(label: String, in output: String) -> Double? {
        guard let value = parseValue(label: label, in: output) else { return nil }
        return firstNumber(in: value)
    }

    private func parseValue(label: String, in output: String) -> String? {
        for line in output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix(label),
                  let range = trimmed.range(of: ":")
            else {
                continue
            }
            let value = trimmed[range.upperBound...].trimmingCharacters(in: .whitespaces)
            return value.isEmpty ? nil : value
        }
        return nil
    }

    private func thresholdDetail(warning: Double?, critical: Double?, health: String?) -> String? {
        var parts: [String] = []
        if let warning {
            parts.append("警戒 \(Int(warning))°C")
        }
        if let critical {
            parts.append("临界 \(Int(critical))°C")
        }
        if let health {
            parts.append("SMART \(health)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

struct BatteryTemperatureProvider {
    func readSensor() -> TemperatureSensor? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        guard boolProperty("BatteryInstalled", service: service) != false else {
            return nil
        }

        guard let rawTemperature = numberProperty("Temperature", service: service)
            ?? nestedNumberProperty("Temperature", dictionaryKey: "BatteryData", service: service)
        else {
            return nil
        }

        let celsius = decodeBatteryTemperature(rawTemperature)
        guard (0...100).contains(celsius) else { return nil }

        return TemperatureSensor(
            id: "battery-pack",
            key: "Battery",
            name: "电池包",
            group: .battery,
            celsius: celsius,
            dataType: "IORegistry",
            source: "IOKit",
            detail: "AppleSmartBattery",
            warningThreshold: 40,
            criticalThreshold: 48,
            updatedAt: Date()
        )
    }

    private func numberProperty(_ key: String, service: io_service_t) -> Double? {
        guard let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else {
            return nil
        }

        if let number = value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }

    private func nestedNumberProperty(_ key: String, dictionaryKey: String, service: io_service_t) -> Double? {
        guard let value = IORegistryEntryCreateCFProperty(service, dictionaryKey as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue(),
              let dictionary = value as? [String: Any],
              let number = dictionary[key] as? NSNumber
        else {
            return nil
        }
        return number.doubleValue
    }

    private func boolProperty(_ key: String, service: io_service_t) -> Bool? {
        guard let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else {
            return nil
        }
        return (value as? NSNumber)?.boolValue
    }

    private func decodeBatteryTemperature(_ raw: Double) -> Double {
        if raw > 2000 {
            return raw / 10.0 - 273.15
        }
        if raw > 120 {
            return raw / 10.0
        }
        return raw
    }
}

struct SystemThermalProvider {
    func readMetrics() -> SystemThermalMetrics {
        guard let output = try? run("/usr/bin/pmset", arguments: ["-g", "therm"]) else {
            return .empty
        }

        return SystemThermalMetrics(
            schedulerLimit: parseInt("CPU_Scheduler_Limit", in: output),
            speedLimit: parseInt("CPU_Speed_Limit", in: output),
            availableCPUs: parseInt("CPU_Available_CPUs", in: output),
            thermalWarningRecorded: output.contains("No thermal warning level has been recorded") ? false : nil,
            performanceWarningRecorded: output.contains("No performance warning level has been recorded") ? false : nil,
            updatedAt: Date()
        )
    }

    private func parseInt(_ label: String, in output: String) -> Int? {
        for line in output.components(separatedBy: .newlines) where line.contains(label) {
            guard let value = line.components(separatedBy: "=").last?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            else {
                continue
            }
            return Int(value)
        }
        return nil
    }
}

struct ProcessHeatProvider {
    func readTopProcesses(limit: Int = 5) -> [TopCPUProcess] {
        guard let output = try? run("/bin/sh", arguments: ["-c", "ps -axo pid=,pcpu=,comm= -r | head -n \(max(1, limit + 8))"]) else {
            return []
        }

        return output
            .split(separator: "\n")
            .compactMap { line -> TopCPUProcess? in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                let parts = trimmed.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
                guard parts.count == 3,
                      let pid = Int(parts[0]),
                      let cpu = Double(parts[1])
                else {
                    return nil
                }
                let name = URL(fileURLWithPath: String(parts[2])).lastPathComponent
                return TopCPUProcess(id: pid, pid: pid, name: name, cpuPercent: cpu)
            }
            .filter { $0.cpuPercent > 1 }
            .prefix(limit)
            .map { $0 }
    }
}

enum ProviderError: LocalizedError {
    case unavailable(String)

    var errorDescription: String? {
        switch self {
        case .unavailable(let message): return message
        }
    }
}

@discardableResult
func run(_ launchPath: String, arguments: [String]) throws -> String {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: launchPath)
    process.arguments = arguments
    process.standardOutput = pipe
    process.standardError = pipe

    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(data: data, encoding: .utf8) ?? ""
}

private func firstNumber(in text: String) -> Double? {
    allNumbers(in: text).first
}

private func allNumbers(in text: String) -> [Double] {
    let pattern = #"[-+]?\d+(?:\.\d+)?"#
    guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    return regex.matches(in: text, range: range).compactMap { match in
        guard let valueRange = Range(match.range, in: text) else { return nil }
        return Double(text[valueRange])
    }
}
