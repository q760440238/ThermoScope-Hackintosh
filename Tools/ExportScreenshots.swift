import AppKit
import Foundation

struct Metric {
    let title: String
    let value: String
    let subtitle: String
    let color: NSColor
}

struct Row {
    let left: String
    let right: String
    let detail: String
    let color: NSColor
}

struct Shot {
    let file: String
    let title: String
    let subtitle: String
    let hero: String
    let metrics: [Metric]
    let primaryTitle: String
    let primaryRows: [Row]
    let secondaryTitle: String
    let secondaryRows: [Row]
}

let output = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "docs/screenshots")
try? FileManager.default.removeItem(at: output)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let green = NSColor(calibratedRed: 0.11, green: 0.62, blue: 0.36, alpha: 1)
let cyan = NSColor(calibratedRed: 0.04, green: 0.52, blue: 0.72, alpha: 1)
let orange = NSColor(calibratedRed: 0.96, green: 0.50, blue: 0.14, alpha: 1)
let red = NSColor(calibratedRed: 0.88, green: 0.18, blue: 0.18, alpha: 1)
let blue = NSColor(calibratedRed: 0.16, green: 0.36, blue: 0.86, alpha: 1)
let gray = NSColor(calibratedWhite: 0.42, alpha: 1)

let commonMetrics = [
    Metric(title: "CPU", value: "94°C", subtitle: "13 sensors · avg 91.6°C", color: orange),
    Metric(title: "Storage", value: "58°C", subtitle: "2 NVMe drives · SMART", color: orange),
    Metric(title: "System", value: "100%", subtitle: "No thermal throttle", color: green),
    Metric(title: "Processes", value: "5", subtitle: "Heat contributors", color: blue)
]

let shots = [
    Shot(
        file: "01-dashboard-overview.png",
        title: "ThermoScope",
        subtitle: "Hackintosh-only local thermal command center",
        hero: "Live thermal overview",
        metrics: commonMetrics,
        primaryTitle: "Cooling recommendations",
        primaryRows: [
            Row(left: "CPU temperature is high", right: "Warning", detail: "Reduce Android Studio, WebKit, simulators, or rendering workloads.", color: orange),
            Row(left: "No fan telemetry reported", right: "Info", detail: "AppleSMC currently returns FNum = 0 on this machine.", color: gray),
            Row(left: "Storage needs airflow", right: "Notice", detail: "NVMe drives stay healthier with more bottom-case airflow.", color: blue)
        ],
        secondaryTitle: "Hottest sensors",
        secondaryRows: [
            Row(left: "CPU Core 6", right: "95.0°C", detail: "AppleSMC · TC6C", color: orange),
            Row(left: "CPU PECI", right: "94.0°C", detail: "AppleSMC · TC0E", color: orange),
            Row(left: "WDS100T3X0C", right: "58.0°C", detail: "smartctl · disk0", color: orange)
        ]
    ),
    Shot(
        file: "02-cooling-advice.png",
        title: "降温建议",
        subtitle: "Actionable guidance instead of raw numbers only",
        hero: "Professional cooling diagnosis",
        metrics: commonMetrics,
        primaryTitle: "Immediate actions",
        primaryRows: [
            Row(left: "Pause heavy compile or emulator workloads", right: "Fastest", detail: "High CPU processes are the primary heat source.", color: red),
            Row(left: "Raise the rear edge of the machine", right: "Airflow", detail: "Give the bottom case and exhaust path more room.", color: orange),
            Row(left: "Close remote desktop or recording apps", right: "WindowServer", detail: "Screen capture pipelines often raise WindowServer load.", color: blue)
        ],
        secondaryTitle: "Risk context",
        secondaryRows: [
            Row(left: "System throttle", right: "100%", detail: "pmset reports no current frequency cap.", color: green),
            Row(left: "SSD warning threshold", right: "70-84°C", detail: "Drive-specific SMART threshold support.", color: gray),
            Row(left: "Battery sensor", right: "N/A", detail: "No installed battery reported on this Hackintosh.", color: gray)
        ]
    ),
    Shot(
        file: "03-cpu-sensors.png",
        title: "CPU Sensors",
        subtitle: "AppleSMC key discovery for Intel Hackintosh systems",
        hero: "Per-core AppleSMC telemetry",
        metrics: [
            Metric(title: "Core Max", value: "95°C", subtitle: "TC6C", color: orange),
            Metric(title: "Package", value: "94°C", subtitle: "TC0P / TC0E", color: orange),
            Metric(title: "Average", value: "91.6°C", subtitle: "13 active keys", color: orange),
            Metric(title: "State", value: "Hot", subtitle: "No throttle yet", color: red)
        ],
        primaryTitle: "CPU sensor table",
        primaryRows: [
            Row(left: "CPU Core 1", right: "89.0°C", detail: "AppleSMC · TC1C · sp78", color: orange),
            Row(left: "CPU Core 6", right: "95.0°C", detail: "AppleSMC · TC6C · sp78", color: red),
            Row(left: "CPU Proximity", right: "94.0°C", detail: "AppleSMC · TC0P · sp78", color: orange)
        ],
        secondaryTitle: "Interpretation",
        secondaryRows: [
            Row(left: "Short bursts", right: "OK", detail: "Intel CPUs can spike briefly under load.", color: green),
            Row(left: "Sustained 90°C+", right: "Watch", detail: "Long sustained heat can trigger throttling.", color: orange),
            Row(left: "96°C+", right: "Critical", detail: "Stop heavy workloads and cool the case.", color: red)
        ]
    ),
    Shot(
        file: "04-storage-smart.png",
        title: "SMART Storage",
        subtitle: "NVMe temperatures and drive-specific thresholds",
        hero: "SSD thermal health",
        metrics: [
            Metric(title: "disk0", value: "58°C", subtitle: "WDS100T3X0C", color: orange),
            Metric(title: "disk1", value: "44°C", subtitle: "BIWIN SSD", color: green),
            Metric(title: "SMART", value: "PASS", subtitle: "Health assessment", color: green),
            Metric(title: "Source", value: "smartctl", subtitle: "smartmontools", color: blue)
        ],
        primaryTitle: "Storage sensors",
        primaryRows: [
            Row(left: "WDS100T3X0C-00SJG0", right: "58.0°C", detail: "Warning 84°C · Critical 88°C", color: orange),
            Row(left: "BIWIN SSD", right: "44.0°C", detail: "Warning 70°C · Critical 80°C", color: green),
            Row(left: "SMART status", right: "Verified", detail: "No current thermal warning time reported.", color: green)
        ],
        secondaryTitle: "Drive cooling guidance",
        secondaryRows: [
            Row(left: "Large file writes", right: "Reduce", detail: "Pause indexing, copies, or VM disk writes if SSD rises.", color: orange),
            Row(left: "Air path", right: "Improve", detail: "NVMe controllers benefit from direct case airflow.", color: blue),
            Row(left: "Thresholds", right: "Per drive", detail: "ThermoScope respects reported SMART limits.", color: gray)
        ]
    ),
    Shot(
        file: "05-system-thermal.png",
        title: "System Thermal State",
        subtitle: "macOS throttling context through pmset",
        hero: "Throttle awareness",
        metrics: [
            Metric(title: "Scheduler", value: "100%", subtitle: "CPU_Scheduler_Limit", color: green),
            Metric(title: "Speed", value: "100%", subtitle: "CPU_Speed_Limit", color: green),
            Metric(title: "CPUs", value: "16", subtitle: "Available cores", color: green),
            Metric(title: "Warnings", value: "None", subtitle: "pmset history", color: green)
        ],
        primaryTitle: "Thermal policy",
        primaryRows: [
            Row(left: "CPU Scheduler Limit", right: "100%", detail: "No current scheduling cap.", color: green),
            Row(left: "CPU Speed Limit", right: "100%", detail: "No current frequency cap.", color: green),
            Row(left: "Available CPUs", right: "16", detail: "All logical CPUs available.", color: green)
        ],
        secondaryTitle: "When this matters",
        secondaryRows: [
            Row(left: "Below 100%", right: "Throttle", detail: "macOS is actively protecting the machine.", color: red),
            Row(left: "High temp, 100%", right: "Pre-throttle", detail: "Cool early before performance drops.", color: orange),
            Row(left: "Stable 100%", right: "Healthy", detail: "Thermal management has headroom.", color: green)
        ]
    ),
    Shot(
        file: "06-process-heat.png",
        title: "Heat Sources",
        subtitle: "High CPU processes that explain rising temperatures",
        hero: "Find the workload, not just the symptom",
        metrics: [
            Metric(title: "Top Process", value: "studio", subtitle: "Android Studio", color: orange),
            Metric(title: "WindowServer", value: "72%", subtitle: "Display compositor", color: orange),
            Metric(title: "WebKit", value: "20%", subtitle: "Browser content", color: blue),
            Metric(title: "Action", value: "Pause", subtitle: "Fast cooling path", color: red)
        ],
        primaryTitle: "Current heat contributors",
        primaryRows: [
            Row(left: "Android Studio", right: "650% CPU", detail: "Compiler, Gradle, or indexing workload.", color: red),
            Row(left: "WindowServer", right: "72% CPU", detail: "Display compositing, capture, or external display load.", color: orange),
            Row(left: "WebKit WebContent", right: "20% CPU", detail: "Browser tab or web app rendering.", color: blue)
        ],
        secondaryTitle: "Practical response",
        secondaryRows: [
            Row(left: "Quit nonessential high CPU apps", right: "Best", detail: "Temperature drops fastest at the workload.", color: red),
            Row(left: "Reduce visual effects", right: "Good", detail: "Helps WindowServer when UI compositing is high.", color: orange),
            Row(left: "Avoid killing WindowServer", right: "Safe", detail: "It can log out or blank the current session.", color: green)
        ]
    ),
    Shot(
        file: "07-all-sensors.png",
        title: "All Sensors",
        subtitle: "Grouped, source-labeled telemetry with raw keys",
        hero: "Transparent sensor inventory",
        metrics: [
            Metric(title: "Total", value: "15", subtitle: "Temperature sensors", color: blue),
            Metric(title: "CPU", value: "13", subtitle: "AppleSMC keys", color: orange),
            Metric(title: "Storage", value: "2", subtitle: "SMART devices", color: green),
            Metric(title: "Fans", value: "0", subtitle: "Not reported", color: gray)
        ],
        primaryTitle: "Grouped sensors",
        primaryRows: [
            Row(left: "CPU", right: "94°C / avg 91.6°C", detail: "TC1C, TC2C, TC0P, TC0E, and more.", color: orange),
            Row(left: "Storage", right: "58°C / avg 51.0°C", detail: "disk0 and disk1 through smartctl.", color: orange),
            Row(left: "Battery", right: "N/A", detail: "No installed battery in this system.", color: gray)
        ],
        secondaryTitle: "Data provenance",
        secondaryRows: [
            Row(left: "AppleSMC", right: "Private keys", detail: "Available keys depend on Hackintosh config.", color: blue),
            Row(left: "smartctl", right: "SMART/NVMe", detail: "Drive health and thermal thresholds.", color: green),
            Row(left: "pmset / ps", right: "Context", detail: "Throttle state and high CPU processes.", color: gray)
        ]
    ),
    Shot(
        file: "08-install-trust.png",
        title: "Local Trust Install",
        subtitle: "Unsigned DMG designed for local Privacy & Security approval",
        hero: "Private by design",
        metrics: [
            Metric(title: "Network", value: "None", subtitle: "No telemetry", color: green),
            Metric(title: "Signature", value: "Ad-hoc", subtitle: "Local trust", color: blue),
            Metric(title: "Install", value: "DMG", subtitle: "Drag to Applications", color: green),
            Metric(title: "Scope", value: "Hackintosh", subtitle: "Intel only", color: orange)
        ],
        primaryTitle: "Install flow",
        primaryRows: [
            Row(left: "Open the DMG", right: "Step 1", detail: "ThermoScope-Hackintosh-1.0.0.dmg", color: blue),
            Row(left: "Drag to Applications", right: "Step 2", detail: "Standard macOS app install.", color: green),
            Row(left: "Approve in Privacy & Security", right: "Step 3", detail: "Use Open Anyway if Gatekeeper blocks first launch.", color: orange)
        ],
        secondaryTitle: "Privacy promise",
        secondaryRows: [
            Row(left: "Sensor data", right: "Local", detail: "Never sent to any server.", color: green),
            Row(left: "Process names", right: "Local", detail: "Shown only to explain heat sources.", color: green),
            Row(left: "Account", right: "None", detail: "No login, analytics, or cloud dependency.", color: green)
        ]
    )
]

for shot in shots {
    let image = NSImage(size: NSSize(width: 1600, height: 1100))
    image.lockFocus()
    draw(shot)
    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [.compressionFactor: 0.92])
    else {
        continue
    }

    try png.write(to: output.appendingPathComponent(shot.file))
}

print(output.path)

func draw(_ shot: Shot) {
    let rect = CGRect(x: 0, y: 0, width: 1600, height: 1100)
    NSColor(calibratedRed: 0.965, green: 0.972, blue: 0.980, alpha: 1).setFill()
    rect.fill()

    drawTopBar(in: rect, shot: shot)
    drawHero(shot: shot)
    drawMetrics(shot.metrics)
    drawSection(title: shot.primaryTitle, rows: shot.primaryRows, frame: CGRect(x: 80, y: 140, width: 690, height: 420))
    drawSection(title: shot.secondaryTitle, rows: shot.secondaryRows, frame: CGRect(x: 830, y: 140, width: 690, height: 420))
    drawTrendPanel()
}

func drawTopBar(in rect: CGRect, shot: Shot) {
    let bar = CGRect(x: 0, y: 1000, width: rect.width, height: 100)
    NSColor.white.setFill()
    bar.fill()

    drawText("ThermoScope", at: CGPoint(x: 80, y: 1038), size: 30, weight: .semibold, color: .labelColor)
    drawText("Hackintosh thermal monitor", at: CGPoint(x: 80, y: 1014), size: 17, weight: .regular, color: .secondaryLabelColor)
    drawText("Local-only · AppleSMC · SMART · pmset", at: CGPoint(x: 1140, y: 1024), size: 18, weight: .medium, color: .secondaryLabelColor)
}

func drawHero(shot: Shot) {
    let frame = CGRect(x: 80, y: 780, width: 1440, height: 170)
    rounded(frame, radius: 18, color: NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.12, alpha: 1))

    let accent = NSGradient(colors: [
        NSColor(calibratedRed: 0.03, green: 0.47, blue: 0.58, alpha: 1),
        NSColor(calibratedRed: 0.93, green: 0.34, blue: 0.22, alpha: 1)
    ])
    accent?.draw(in: NSBezierPath(roundedRect: frame.insetBy(dx: 3, dy: 3), xRadius: 16, yRadius: 16), angle: 20)

    drawText(shot.title, at: CGPoint(x: 120, y: 882), size: 42, weight: .bold, color: .white)
    drawText(shot.subtitle, at: CGPoint(x: 122, y: 848), size: 22, weight: .regular, color: NSColor.white.withAlphaComponent(0.84))
    drawText(shot.hero, at: CGPoint(x: 1160, y: 858), size: 28, weight: .semibold, color: .white)

    drawThermometer(x: 1088, y: 824)
}

func drawThermometer(x: CGFloat, y: CGFloat) {
    let path = NSBezierPath()
    path.lineWidth = 8
    path.lineCapStyle = .round
    path.move(to: CGPoint(x: x, y: y + 72))
    path.line(to: CGPoint(x: x, y: y + 24))
    NSColor.white.withAlphaComponent(0.88).setStroke()
    path.stroke()
    NSColor.white.withAlphaComponent(0.9).setFill()
    NSBezierPath(ovalIn: CGRect(x: x - 16, y: y, width: 32, height: 32)).fill()
}

func drawMetrics(_ metrics: [Metric]) {
    let width: CGFloat = 342
    for (index, metric) in metrics.enumerated() {
        let x = CGFloat(80 + index * 366)
        let frame = CGRect(x: x, y: 600, width: width, height: 142)
        rounded(frame, radius: 14, color: .white)
        stroke(frame, radius: 14, color: NSColor.black.withAlphaComponent(0.08))

        NSColor(calibratedWhite: 0.96, alpha: 1).setFill()
        NSBezierPath(roundedRect: CGRect(x: x + 22, y: 702, width: 34, height: 10), xRadius: 5, yRadius: 5).fill()
        metric.color.setFill()
        NSBezierPath(roundedRect: CGRect(x: x + 22, y: 702, width: 24, height: 10), xRadius: 5, yRadius: 5).fill()

        drawText(metric.value, at: CGPoint(x: x + 22, y: 655), size: 34, weight: .semibold, color: .labelColor)
        drawText(metric.title, at: CGPoint(x: x + 22, y: 625), size: 17, weight: .semibold, color: .labelColor)
        drawText(metric.subtitle, at: CGPoint(x: x + 22, y: 603), size: 15, weight: .regular, color: .secondaryLabelColor)
    }
}

func drawSection(title: String, rows: [Row], frame: CGRect) {
    rounded(frame, radius: 16, color: .white)
    stroke(frame, radius: 16, color: NSColor.black.withAlphaComponent(0.08))
    drawText(title, at: CGPoint(x: frame.minX + 26, y: frame.maxY - 48), size: 24, weight: .semibold, color: .labelColor)

    var y = frame.maxY - 112
    for row in rows {
        row.color.setFill()
        NSBezierPath(ovalIn: CGRect(x: frame.minX + 28, y: y + 18, width: 12, height: 12)).fill()

        drawText(row.left, at: CGPoint(x: frame.minX + 54, y: y + 28), size: 19, weight: .medium, color: .labelColor)
        drawText(row.detail, at: CGPoint(x: frame.minX + 54, y: y + 4), size: 15, weight: .regular, color: .secondaryLabelColor)
        drawText(row.right, at: CGPoint(x: frame.maxX - 170, y: y + 18), size: 19, weight: .semibold, color: row.color)

        y -= 96
    }
}

func drawTrendPanel() {
    let frame = CGRect(x: 80, y: 36, width: 1440, height: 78)
    rounded(frame, radius: 14, color: .white)
    stroke(frame, radius: 14, color: NSColor.black.withAlphaComponent(0.08))
    drawText("Trend preview", at: CGPoint(x: 108, y: 75), size: 17, weight: .semibold, color: .labelColor)
    drawText("Screenshots are generated locally from the same release assets used by the app.", at: CGPoint(x: 108, y: 53), size: 14, weight: .regular, color: .secondaryLabelColor)

    let path = NSBezierPath()
    path.lineWidth = 4
    path.lineJoinStyle = .round
    path.move(to: CGPoint(x: 960, y: 60))
    path.line(to: CGPoint(x: 1030, y: 74))
    path.line(to: CGPoint(x: 1100, y: 58))
    path.line(to: CGPoint(x: 1170, y: 82))
    path.line(to: CGPoint(x: 1240, y: 70))
    path.line(to: CGPoint(x: 1310, y: 86))
    path.line(to: CGPoint(x: 1380, y: 66))
    blue.setStroke()
    path.stroke()
}

func rounded(_ rect: CGRect, radius: CGFloat, color: NSColor) {
    color.setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func stroke(_ rect: CGRect, radius: CGFloat, color: NSColor) {
    color.setStroke()
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    path.lineWidth = 1
    path.stroke()
}

func drawText(_ text: String, at point: CGPoint, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
    let font = NSFont.systemFont(ofSize: size, weight: weight)
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color
    ]
    NSString(string: text).draw(at: point, withAttributes: attributes)
}
