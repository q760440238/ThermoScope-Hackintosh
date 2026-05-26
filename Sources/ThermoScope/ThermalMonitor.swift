import Combine
import Foundation

final class ThermalMonitor: ObservableObject {
    @Published private(set) var snapshot: ThermalSnapshot = .empty
    @Published private(set) var history: [ThermalHistoryPoint] = []
    @Published private(set) var errorMessage: String?
    @Published private(set) var isRefreshing = false

    var refreshInterval: TimeInterval = 2.0 {
        didSet {
            refreshInterval = max(1.0, min(30.0, refreshInterval))
            restartTimer()
        }
    }

    private let queue = DispatchQueue(label: "app.thermoscope.monitor", qos: .userInitiated)
    private var timer: Timer?
    private var smcClient: SMCClient?
    private let storageProvider = StorageTemperatureProvider()
    private let batteryProvider = BatteryTemperatureProvider()
    private let systemThermalProvider = SystemThermalProvider()
    private let processHeatProvider = ProcessHeatProvider()
    private var cachedStorageSensors: [TemperatureSensor] = []
    private var cachedStorageMessage: String?
    private var lastStorageReadAt = Date.distantPast
    private var cachedSystemMetrics: SystemThermalMetrics = .empty
    private var cachedTopProcesses: [TopCPUProcess] = []
    private var lastContextReadAt = Date.distantPast

    func start() {
        refresh()
        restartTimer()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true

        queue.async { [weak self] in
            guard let self else { return }

            let result: Result<ThermalSnapshot, Error> = Result {
                if self.smcClient == nil {
                    self.smcClient = try SMCClient()
                }

                guard let client = self.smcClient else {
                    throw SMCError.serviceUnavailable
                }

                let now = Date()
                var messages: [String] = []
                var sensors = try client.readTemperatureSensors()
                sensors.append(contentsOf: self.readBatterySensors())
                sensors.append(contentsOf: self.readStorageSensors(now: now))

                if let cachedStorageMessage = self.cachedStorageMessage {
                    messages.append(cachedStorageMessage)
                }

                let context = self.readSystemContext(now: now)

                return ThermalSnapshot(
                    sensors: sensors.sorted {
                        if $0.group == $1.group {
                            return $0.name < $1.name
                        }
                        return $0.group < $1.group
                    },
                    fans: client.readFans(),
                    thermalMetrics: context.metrics,
                    topProcesses: context.processes,
                    providerMessages: messages,
                    updatedAt: now
                )
            }

            DispatchQueue.main.async {
                self.isRefreshing = false
                switch result {
                case .success(let snapshot):
                    self.errorMessage = snapshot.sensors.isEmpty
                        ? "未读取到可用温度传感器。"
                        : nil
                    self.snapshot = snapshot
                    self.appendHistory(snapshot)
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func temperature(for metric: MenuMetric) -> Double? {
        snapshot.temperature(for: metric)
    }

    private func restartTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        timer?.tolerance = refreshInterval * 0.2
    }

    private func appendHistory(_ snapshot: ThermalSnapshot) {
        let point = ThermalHistoryPoint(
            date: snapshot.updatedAt,
            overall: snapshot.maxTemperature,
            cpu: snapshot.cpuTemperature,
            gpu: snapshot.gpuTemperature,
            storage: snapshot.storageTemperature,
            battery: snapshot.batteryTemperature
        )

        history.append(point)
        if history.count > 120 {
            history.removeFirst(history.count - 120)
        }
    }

    private func readBatterySensors() -> [TemperatureSensor] {
        batteryProvider.readSensor().map { [$0] } ?? []
    }

    private func readStorageSensors(now: Date) -> [TemperatureSensor] {
        guard now.timeIntervalSince(lastStorageReadAt) >= 15 || lastStorageReadAt == .distantPast else {
            return cachedStorageSensors
        }

        lastStorageReadAt = now
        do {
            cachedStorageSensors = try storageProvider.readSensors()
            cachedStorageMessage = cachedStorageSensors.isEmpty ? "SMART 硬盘温度暂不可用。" : nil
        } catch {
            cachedStorageSensors = []
            cachedStorageMessage = error.localizedDescription
        }
        return cachedStorageSensors
    }

    private func readSystemContext(now: Date) -> (metrics: SystemThermalMetrics, processes: [TopCPUProcess]) {
        guard now.timeIntervalSince(lastContextReadAt) >= 8 || lastContextReadAt == .distantPast else {
            return (cachedSystemMetrics, cachedTopProcesses)
        }

        lastContextReadAt = now
        cachedSystemMetrics = systemThermalProvider.readMetrics()
        cachedTopProcesses = processHeatProvider.readTopProcesses()
        return (cachedSystemMetrics, cachedTopProcesses)
    }
}
