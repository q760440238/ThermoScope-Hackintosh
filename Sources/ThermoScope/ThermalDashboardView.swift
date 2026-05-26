import AppKit
import SwiftUI

struct ThermalDashboardView: View {
    @ObservedObject var monitor: ThermalMonitor
    @Environment(\.temperatureUnit) private var unit
    @AppStorage("temperatureUnit") private var unitRawValue = TemperatureUnit.celsius.rawValue
    @AppStorage("menuMetric") private var menuMetricRawValue = MenuMetric.cpu.rawValue
    @State private var selectedGroup: SensorGroup? = .cpu

    private var snapshot: ThermalSnapshot { monitor.snapshot }
    private var menuMetric: MenuMetric { MenuMetric(rawValue: menuMetricRawValue) ?? .cpu }
    private var recommendations: [CoolingRecommendation] {
        ThermalAdvisor.recommendations(snapshot: snapshot, history: monitor.history)
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()

            ScrollView {
                VStack(spacing: 14) {
                    summaryGrid
                    systemSection
                    recommendationSection
                    trendSection
                    hottestSection
                    processSection
                    fanSection
                    sensorSection
                    footer
                }
                .padding(16)
            }
            .frame(width: 560, height: 740)
        }
        .background(.regularMaterial)
    }

    private var header: some View {
        HStack(spacing: 14) {
            StateBadge(state: snapshot.state, size: 52)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("ThermoScope")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                    Text(snapshot.state.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.thermal(snapshot.state))
                }
                Text(headerSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(unit.formatted(snapshot.maxTemperature))
                    .font(.system(size: 25, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text("最高温")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Button {
                monitor.refresh()
            } label: {
                Image(systemName: monitor.isRefreshing ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("刷新")

            Button {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(.borderless)
            .help("设置")

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help("退出")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var headerSubtitle: String {
        if let errorMessage = monitor.errorMessage {
            return errorMessage
        }
        guard snapshot.updatedAt != .distantPast else {
            return "等待传感器数据"
        }
        return "\(snapshot.sensors.count) 个温度 · \(snapshot.fans.count) 个风扇 · \(snapshot.sourceSummary()) · \(relativeUpdateText)"
    }

    private var relativeUpdateText: String {
        let seconds = max(0, Int(Date().timeIntervalSince(snapshot.updatedAt)))
        if seconds < 2 { return "刚刚更新" }
        return "\(seconds) 秒前"
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            MetricTile(
                title: "CPU",
                value: unit.formatted(snapshot.cpuTemperature),
                subtitle: groupSubtitle(.cpu),
                state: ThermalState.from(celsius: snapshot.cpuTemperature),
                symbolName: SensorGroup.cpu.symbolName,
                isSelected: menuMetric == .cpu
            ) {
                menuMetricRawValue = MenuMetric.cpu.rawValue
            }

            MetricTile(
                title: "GPU",
                value: unit.formatted(snapshot.gpuTemperature),
                subtitle: groupSubtitle(.gpu),
                state: ThermalState.from(celsius: snapshot.gpuTemperature),
                symbolName: SensorGroup.gpu.symbolName,
                isSelected: menuMetric == .gpu
            ) {
                menuMetricRawValue = MenuMetric.gpu.rawValue
            }

            MetricTile(
                title: "硬盘",
                value: unit.formatted(snapshot.storageTemperature),
                subtitle: groupSubtitle(.storage),
                state: ThermalState.from(celsius: snapshot.storageTemperature),
                symbolName: SensorGroup.storage.symbolName,
                isSelected: menuMetric == .storage
            ) {
                menuMetricRawValue = MenuMetric.storage.rawValue
            }

            MetricTile(
                title: "电池",
                value: unit.formatted(snapshot.batteryTemperature),
                subtitle: groupSubtitle(.battery),
                state: ThermalState.from(celsius: snapshot.batteryTemperature),
                symbolName: SensorGroup.battery.symbolName,
                isSelected: menuMetric == .battery
            ) {
                menuMetricRawValue = MenuMetric.battery.rawValue
            }

            MetricTile(
                title: "平均",
                value: unit.formatted(snapshot.averageTemperature),
                subtitle: "\(snapshot.sensors.count) 个读数",
                state: ThermalState.from(celsius: snapshot.averageTemperature),
                symbolName: "gauge.medium",
                isSelected: false
            ) {}

            MetricTile(
                title: "总体",
                value: unit.formatted(snapshot.maxTemperature),
                subtitle: "菜单栏指标",
                state: snapshot.state,
                symbolName: "thermometer.sun",
                isSelected: menuMetric == .overall
            ) {
                menuMetricRawValue = MenuMetric.overall.rawValue
            }
        }
    }

    private func groupSubtitle(_ group: SensorGroup) -> String {
        let sensors = snapshot.sensors.filter { $0.group == group }
        guard !sensors.isEmpty else { return "无读数" }
        let average = unit.formatted(snapshot.averageTemperature(in: group), precision: 1)
        return "\(sensors.count) 个 · 均值 \(average)"
    }

    private var systemSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "系统热状态", symbolName: "speedometer")

                HStack(spacing: 8) {
                    StatusPill(
                        title: "调度上限",
                        value: snapshot.thermalMetrics.schedulerLimit.map { "\($0)%" } ?? "--",
                        isWarning: snapshot.thermalMetrics.schedulerLimit.map { $0 < 100 } ?? false
                    )
                    StatusPill(
                        title: "频率上限",
                        value: snapshot.thermalMetrics.speedLimit.map { "\($0)%" } ?? "--",
                        isWarning: snapshot.thermalMetrics.speedLimit.map { $0 < 100 } ?? false
                    )
                    StatusPill(
                        title: "可用核心",
                        value: snapshot.thermalMetrics.availableCPUs.map(String.init) ?? "--",
                        isWarning: false
                    )
                    StatusPill(
                        title: "SMART 硬盘",
                        value: snapshot.sensors.contains { $0.source == "smartctl" } ? "已接入" : "未接入",
                        isWarning: !snapshot.sensors.contains { $0.source == "smartctl" }
                    )
                }
            }
        }
    }

    private var recommendationSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "降温建议", symbolName: "lightbulb")

                ForEach(recommendations.prefix(5)) { recommendation in
                    RecommendationRow(recommendation: recommendation)
                }
            }
        }
    }

    private var trendSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionHeader(title: "温度趋势", symbolName: "chart.xyaxis.line")
                    Spacer()
                    Text("最近 \(monitor.history.count) 次采样")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                TrendChart(history: monitor.history, metric: menuMetric)
                    .frame(height: 126)
            }
        }
    }

    private var hottestSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "最高温传感器", symbolName: "flame")

                if snapshot.hottestSensors.isEmpty {
                    EmptyRow(text: "暂无传感器读数。")
                } else {
                    ForEach(snapshot.hottestSensors) { sensor in
                        SensorRow(sensor: sensor, unit: unit, compact: true)
                    }
                }
            }
        }
    }

    private var processSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "热负载进程", symbolName: "list.bullet.rectangle")

                if snapshot.topProcesses.isEmpty {
                    EmptyRow(text: "没有明显的高 CPU 进程。")
                } else {
                    ForEach(snapshot.topProcesses) { process in
                        ProcessRow(process: process)
                    }
                }
            }
        }
    }

    private var fanSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeader(title: "风扇", symbolName: "fan")
                    Spacer()
                    Text(snapshot.fans.isEmpty ? "未报告" : "\(snapshot.fans.count) 个")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if snapshot.fans.isEmpty {
                    EmptyRow(text: "当前系统没有通过 AppleSMC 暴露风扇转速。")
                } else {
                    ForEach(snapshot.fans) { fan in
                        FanRow(fan: fan)
                    }
                }
            }
        }
    }

    private var sensorSection: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeader(title: "全部传感器", symbolName: "dot.radiowaves.left.and.right")
                    Spacer()
                    Picker("分组", selection: Binding(
                        get: { selectedGroup ?? snapshot.groupedSensors.first?.group ?? .cpu },
                        set: { selectedGroup = $0 }
                    )) {
                        ForEach(snapshot.groupedSensors.map(\.group), id: \.self) { group in
                            Text(group.title).tag(group)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 120)
                }

                let groups = snapshot.groupedSensors
                if groups.isEmpty {
                    EmptyRow(text: "温度传感器不可用。")
                } else {
                    ForEach(groups, id: \.group) { item in
                        DisclosureGroup(isExpanded: Binding(
                            get: { selectedGroup == item.group },
                            set: { isExpanded in selectedGroup = isExpanded ? item.group : nil }
                        )) {
                            VStack(spacing: 9) {
                                ForEach(item.sensors) { sensor in
                                    SensorRow(sensor: sensor, unit: unit, compact: false)
                                }
                            }
                            .padding(.top, 8)
                        } label: {
                            HStack {
                                Label(item.group.title, systemImage: item.group.symbolName)
                                Spacer()
                                Text(groupLabel(for: item.group, sensors: item.sensors))
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                    .monospacedDigit()
                            }
                        }
                    }
                }
            }
        }
    }

    private func groupLabel(for group: SensorGroup, sensors: [TemperatureSensor]) -> String {
        let maxValue = unit.formatted(sensors.map(\.celsius).max())
        let average = unit.formatted(snapshot.averageTemperature(in: group), precision: 1)
        return "\(maxValue) / 均 \(average)"
    }

    private var footer: some View {
        HStack {
            Label(snapshot.sourceSummary(), systemImage: "bolt.horizontal.circle")
            Spacer()
            Text("刷新 \(Int(monitor.refreshInterval))s · \(relativeUpdateText)")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 2)
    }
}

struct ThermalSettingsView: View {
    @ObservedObject var monitor: ThermalMonitor
    @Environment(\.temperatureUnit) private var unit
    @AppStorage("temperatureUnit") private var unitRawValue = TemperatureUnit.celsius.rawValue
    @AppStorage("menuMetric") private var menuMetricRawValue = MenuMetric.cpu.rawValue
    @State private var refreshInterval: Double = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                StateBadge(state: monitor.snapshot.state, size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text("ThermoScope")
                        .font(.title3.weight(.semibold))
                    Text("AppleSMC + SMART 热监控")
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Picker("温度单位", selection: $unitRawValue) {
                ForEach(TemperatureUnit.allCases) { unit in
                    Text(unit.title).tag(unit.rawValue)
                }
            }
            .pickerStyle(.segmented)

            Picker("菜单栏指标", selection: $menuMetricRawValue) {
                ForEach(MenuMetric.allCases) { metric in
                    Text(metric.title).tag(metric.rawValue)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("刷新间隔")
                    Spacer()
                    Text("\(Int(refreshInterval))s")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Slider(value: $refreshInterval, in: 1...15, step: 1) {
                    Text("刷新间隔")
                } minimumValueLabel: {
                    Text("1")
                } maximumValueLabel: {
                    Text("15")
                }
            }

            HStack {
                Button {
                    monitor.refreshInterval = refreshInterval
                    monitor.refresh()
                } label: {
                    Label("应用", systemImage: "checkmark")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                } label: {
                    Label("显示应用", systemImage: "folder")
                }
                .buttonStyle(.bordered)

                Spacer()
            }
        }
        .onAppear {
            refreshInterval = monitor.refreshInterval
        }
    }
}

private struct SectionHeader: View {
    let title: String
    let symbolName: String

    var body: some View {
        Label(title, systemImage: symbolName)
            .font(.headline)
    }
}

private struct StateBadge: View {
    let state: ThermalState
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.16))
            Circle()
                .stroke(color.opacity(0.35), lineWidth: 1)
            Image(systemName: state.symbolName)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
    }

    private var color: Color {
        Color.thermal(state)
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let subtitle: String
    let state: ThermalState
    let symbolName: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Image(systemName: symbolName)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.thermal(state))
                    Spacer()
                    if isSelected {
                        Image(systemName: "menubar.rectangle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(value)
                    .font(.system(size: 25, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.68)
                    .lineLimit(1)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 122, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.11) : Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct StatusPill: View {
    let title: String
    let value: String
    let isWarning: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.callout, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 9)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill((isWarning ? Color.orange : Color.primary).opacity(isWarning ? 0.12 : 0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke((isWarning ? Color.orange : Color.primary).opacity(isWarning ? 0.25 : 0.08), lineWidth: 1)
        )
    }
}

private struct RecommendationRow: View {
    let recommendation: CoolingRecommendation

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: recommendation.level.symbolName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.recommendation(recommendation.level))
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(recommendation.title)
                        .font(.callout.weight(.semibold))
                    Text(recommendation.level.title)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.recommendation(recommendation.level))
                }

                Text(recommendation.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(recommendation.action)
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }
}

private struct Panel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
    }
}

private struct EmptyRow: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
            Text(text)
            Spacer()
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .padding(.vertical, 4)
    }
}

private struct SensorRow: View {
    let sensor: TemperatureSensor
    let unit: TemperatureUnit
    let compact: Bool

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color.thermal(sensor.state))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(sensor.name)
                        .font(.callout)
                        .lineLimit(1)
                    Text(sensor.source)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.06))
                        )
                }

                if !compact {
                    Text(sensorDetailText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer()

            Text(unit.formatted(sensor.celsius, precision: 1))
                .font(.system(.callout, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 3)
    }

    private var sensorDetailText: String {
        var parts = ["\(sensor.key) · \(sensor.dataType)"]
        if let detail = sensor.detail {
            parts.append(detail)
        }
        return parts.joined(separator: " · ")
    }
}

private struct ProcessRow: View {
    let process: TopCPUProcess

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "app.dashed")
                .foregroundStyle(.secondary)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text(process.name)
                    .font(.callout)
                    .lineLimit(1)
                Text("PID \(process.pid)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(String(format: "%.0f%% CPU", process.cpuPercent))
                .font(.system(.callout, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 3)
    }
}

private struct FanRow: View {
    let fan: FanSensor

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(fan.name)
                    .font(.callout)
                Spacer()
                Text(String(format: "%.0f RPM", fan.rpm))
                    .font(.system(.callout, design: .rounded, weight: .semibold))
                    .monospacedDigit()
            }

            ProgressView(value: fan.loadFraction ?? 0)
                .tint(.accentColor)
        }
    }
}

private struct TrendChart: View {
    let history: [ThermalHistoryPoint]
    let metric: MenuMetric

    var body: some View {
        Canvas { context, size in
            let values = history.compactMap(value)
            guard values.count >= 2 else {
                drawEmptyState(context: &context, size: size)
                return
            }

            let minimum = max(0, (values.min() ?? 0) - 4)
            let maximum = min(130, (values.max() ?? 100) + 4)
            let range = max(1, maximum - minimum)
            let stepX = size.width / CGFloat(values.count - 1)

            for fraction in [0.25, 0.5, 0.75] {
                let y = size.height * fraction
                var grid = Path()
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(grid, with: .color(.secondary.opacity(0.10)), lineWidth: 1)
            }

            var fillPath = Path()
            var linePath = Path()
            for (index, reading) in values.enumerated() {
                let x = CGFloat(index) * stepX
                let y = size.height - CGFloat((reading - minimum) / range) * size.height
                if index == 0 {
                    linePath.move(to: CGPoint(x: x, y: y))
                    fillPath.move(to: CGPoint(x: x, y: size.height))
                    fillPath.addLine(to: CGPoint(x: x, y: y))
                } else {
                    linePath.addLine(to: CGPoint(x: x, y: y))
                    fillPath.addLine(to: CGPoint(x: x, y: y))
                }
            }
            fillPath.addLine(to: CGPoint(x: size.width, y: size.height))
            fillPath.closeSubpath()

            context.fill(fillPath, with: .color(.accentColor.opacity(0.12)))
            context.stroke(linePath, with: .color(.accentColor), lineWidth: 2.4)
        }
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color(nsColor: .textBackgroundColor).opacity(0.45))
        )
        .overlay(alignment: .topLeading) {
            Text(metric.title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(8)
        }
    }

    private func value(_ point: ThermalHistoryPoint) -> Double? {
        switch metric {
        case .overall: return point.overall
        case .cpu: return point.cpu
        case .gpu: return point.gpu
        case .storage: return point.storage
        case .battery: return point.battery
        }
    }

    private func drawEmptyState(context: inout GraphicsContext, size: CGSize) {
        let text = Text("正在采样").font(.caption)
        context.draw(text, at: CGPoint(x: size.width / 2, y: size.height / 2))
    }
}

private extension Color {
    static func thermal(_ state: ThermalState) -> Color {
        switch state {
        case .unavailable: return .secondary
        case .cool: return .cyan
        case .normal: return .green
        case .warm: return .orange
        case .hot: return .red
        case .critical: return .pink
        }
    }

    static func recommendation(_ level: RecommendationLevel) -> Color {
        switch level {
        case .info: return .secondary
        case .notice: return .accentColor
        case .warning: return .orange
        case .critical: return .red
        }
    }
}
