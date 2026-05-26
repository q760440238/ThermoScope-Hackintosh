import AppKit
import Darwin
import SwiftUI

@main
enum ThermoScopeLauncher {
    static func main() {
        if CommandLine.arguments.contains("--dump-sensors") {
            exit(DiagnosticRunner.run())
        }

        if let key = DiagnosticRunner.requestedKey {
            exit(DiagnosticRunner.dumpKey(key))
        }

        ThermoScopeApp.main()
    }
}

struct ThermoScopeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var monitor = ThermalMonitor()
    @AppStorage("temperatureUnit") private var unitRawValue = TemperatureUnit.celsius.rawValue
    @AppStorage("menuMetric") private var menuMetricRawValue = MenuMetric.cpu.rawValue

    var body: some Scene {
        MenuBarExtra {
            ThermalDashboardView(monitor: monitor)
                .environment(\.temperatureUnit, temperatureUnit)
                .onAppear {
                    monitor.start()
                }
        } label: {
            MenuBarLabel(
                snapshot: monitor.snapshot,
                unit: temperatureUnit,
                metric: menuMetric
            )
            .onAppear {
                monitor.start()
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            ThermalSettingsView(monitor: monitor)
                .environment(\.temperatureUnit, temperatureUnit)
                .padding(20)
                .frame(width: 420)
        }
    }

    private var temperatureUnit: TemperatureUnit {
        TemperatureUnit(rawValue: unitRawValue) ?? .celsius
    }

    private var menuMetric: MenuMetric {
        MenuMetric(rawValue: menuMetricRawValue) ?? .cpu
    }
}

enum DiagnosticRunner {
    static var requestedKey: String? {
        guard let index = CommandLine.arguments.firstIndex(of: "--dump-key"),
              CommandLine.arguments.indices.contains(index + 1)
        else {
            return nil
        }
        return CommandLine.arguments[index + 1]
    }

    static func run() -> Int32 {
        var sensors: [TemperatureSensor] = []
        var fans: [FanSensor] = []
        var messages: [String] = []

        do {
            let client = try SMCClient()
            sensors.append(contentsOf: try client.readTemperatureSensors())
            fans = client.readFans()
        } catch {
            messages.append("AppleSMC: \(error.localizedDescription)")
        }

        do {
            sensors.append(contentsOf: try StorageTemperatureProvider().readSensors())
        } catch {
            messages.append("SMART: \(error.localizedDescription)")
        }

        if let battery = BatteryTemperatureProvider().readSensor() {
            sensors.append(battery)
        }

        let metrics = SystemThermalProvider().readMetrics()
        let processes = ProcessHeatProvider().readTopProcesses()
        let snapshot = ThermalSnapshot(
            sensors: sensors.sorted {
                if $0.group == $1.group {
                    return $0.name < $1.name
                }
                return $0.group < $1.group
            },
            fans: fans,
            thermalMetrics: metrics,
            topProcesses: processes,
            providerMessages: messages,
            updatedAt: Date()
        )

        print("ThermoScope diagnostics")
        print("Sources: \(snapshot.sourceSummary())")
        print("System: \(metrics.summary)")
        print("Sensors: \(snapshot.sensors.count)")
        for sensor in snapshot.sensors {
            print(String(format: "%-8@ %-10@ %-30@ %7.2f°C  %@", sensor.key as NSString, sensor.source as NSString, sensor.name as NSString, sensor.celsius, sensor.group.title))
        }

        print("Fans: \(fans.count)")
        for fan in fans {
            print(String(format: "%-20@ %7.0f RPM", fan.name as NSString, fan.rpm))
        }

        print("Top CPU processes: \(processes.count)")
        for process in processes {
            print(String(format: "%-8d %-28@ %7.1f%%", process.pid, process.name as NSString, process.cpuPercent))
        }

        print("Recommendations:")
        for item in ThermalAdvisor.recommendations(snapshot: snapshot, history: []) {
            print("- [\(item.level.title)] \(item.title): \(item.action)")
        }

        if !messages.isEmpty {
            print("Messages:")
            for message in messages {
                print("- \(message)")
            }
        }
        return messages.contains { $0.hasPrefix("AppleSMC") } && sensors.isEmpty ? 1 : 0
    }

    static func dumpKey(_ key: String) -> Int32 {
        do {
            let client = try SMCClient()
            let value = try client.diagnosticValue(for: key)
            print("Key: \(value.key)")
            print("Type: \(value.dataType)")
            print("Size: \(value.dataSize)")
            print("Bytes: \(value.bytes.map { String(format: "%02X", $0) }.joined(separator: " "))")
            print("Number: \(value.number.map { String(format: "%.4f", $0) } ?? "nil")")
            print("String: \(value.string ?? "nil")")
            return 0
        } catch {
            fputs("ThermoScope key dump failed: \(error.localizedDescription)\n", stderr)
            return 1
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

private struct MenuBarLabel: View {
    let snapshot: ThermalSnapshot
    let unit: TemperatureUnit
    let metric: MenuMetric

    var body: some View {
        let value = snapshot.temperature(for: metric)
        Label {
            Text(value.map { unit.formatted($0) } ?? "--")
        } icon: {
            Image(systemName: ThermalState.from(celsius: value).symbolName)
        }
    }
}

private struct TemperatureUnitKey: EnvironmentKey {
    static let defaultValue: TemperatureUnit = .celsius
}

extension EnvironmentValues {
    var temperatureUnit: TemperatureUnit {
        get { self[TemperatureUnitKey.self] }
        set { self[TemperatureUnitKey.self] = newValue }
    }
}
