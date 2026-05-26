import Foundation

struct SensorMetadata {
    let name: String
    let group: SensorGroup
}

enum SensorCatalog {
    static func metadata(for key: String) -> SensorMetadata {
        if let metadata = known[key] {
            return metadata
        }

        if key.hasPrefix("TC") {
            return SensorMetadata(name: cpuName(for: key), group: .cpu)
        }

        if key.hasPrefix("TG") {
            return SensorMetadata(name: gpuName(for: key), group: .gpu)
        }

        if key.hasPrefix("TB") {
            return SensorMetadata(name: "Battery \(suffixName(for: key))", group: .battery)
        }

        if key.hasPrefix("TM") {
            return SensorMetadata(name: "Memory \(suffixName(for: key))", group: .memory)
        }

        if key.hasPrefix("TN") || key.hasPrefix("TH") || key.hasPrefix("TP") || key.hasPrefix("Ts") {
            return SensorMetadata(name: boardName(for: key), group: .board)
        }

        if key.hasPrefix("TW") || key.hasPrefix("TA") {
            return SensorMetadata(name: wirelessOrAmbientName(for: key), group: key.hasPrefix("TW") ? .wireless : .ambient)
        }

        if key.hasPrefix("TS") || key.hasPrefix("TD") {
            return SensorMetadata(name: storageName(for: key), group: .storage)
        }

        return SensorMetadata(name: "Sensor \(key)", group: .unknown)
    }

    private static func cpuName(for key: String) -> String {
        if key.count >= 3 {
            let characters = Array(key)
            if characters[2].isNumber && key.hasSuffix("C") {
                return "CPU Core \(characters[2])"
            }
        }
        return "CPU \(suffixName(for: key))"
    }

    private static func gpuName(for key: String) -> String {
        "GPU \(suffixName(for: key))"
    }

    private static func storageName(for key: String) -> String {
        "Drive \(suffixName(for: key))"
    }

    private static func boardName(for key: String) -> String {
        if key.hasPrefix("TH") {
            return "Heatsink \(suffixName(for: key))"
        }
        if key.hasPrefix("TN") {
            return "Northbridge \(suffixName(for: key))"
        }
        if key.hasPrefix("TP") {
            return "Power \(suffixName(for: key))"
        }
        return "Board \(suffixName(for: key))"
    }

    private static func wirelessOrAmbientName(for key: String) -> String {
        key.hasPrefix("TW") ? "Wireless \(suffixName(for: key))" : "Ambient \(suffixName(for: key))"
    }

    private static func suffixName(for key: String) -> String {
        guard let last = key.last else { return key }
        switch last {
        case "P": return "Proximity"
        case "D": return "Diode"
        case "H": return "Heatsink"
        case "C": return "Core"
        case "E": return "PECI"
        case "T": return "Temperature"
        case "A": return "Ambient"
        case "p": return "Proximity"
        default: return key
        }
    }

    private static let known: [String: SensorMetadata] = [
        "TA0P": SensorMetadata(name: "Ambient Air", group: .ambient),
        "TA1P": SensorMetadata(name: "Ambient Air 2", group: .ambient),

        "TC0P": SensorMetadata(name: "CPU Proximity", group: .cpu),
        "TC0E": SensorMetadata(name: "CPU PECI", group: .cpu),
        "TC0D": SensorMetadata(name: "CPU Diode", group: .cpu),
        "TC0H": SensorMetadata(name: "CPU Heatsink", group: .cpu),
        "TC1C": SensorMetadata(name: "CPU Core 1", group: .cpu),
        "TC2C": SensorMetadata(name: "CPU Core 2", group: .cpu),
        "TC3C": SensorMetadata(name: "CPU Core 3", group: .cpu),
        "TC4C": SensorMetadata(name: "CPU Core 4", group: .cpu),
        "TC5C": SensorMetadata(name: "CPU Core 5", group: .cpu),
        "TC6C": SensorMetadata(name: "CPU Core 6", group: .cpu),
        "TC7C": SensorMetadata(name: "CPU Core 7", group: .cpu),
        "TC8C": SensorMetadata(name: "CPU Core 8", group: .cpu),
        "TC9C": SensorMetadata(name: "CPU Core 9", group: .cpu),

        "TG0P": SensorMetadata(name: "GPU Proximity", group: .gpu),
        "TG0D": SensorMetadata(name: "GPU Diode", group: .gpu),
        "TG0H": SensorMetadata(name: "GPU Heatsink", group: .gpu),
        "TG1P": SensorMetadata(name: "GPU Proximity 2", group: .gpu),
        "TG1D": SensorMetadata(name: "GPU Diode 2", group: .gpu),

        "TB0T": SensorMetadata(name: "Battery", group: .battery),
        "TB1T": SensorMetadata(name: "Battery 2", group: .battery),
        "TB2T": SensorMetadata(name: "Battery 3", group: .battery),
        "TB3T": SensorMetadata(name: "Battery 4", group: .battery),

        "TH0P": SensorMetadata(name: "Heatsink Proximity", group: .board),
        "TH1P": SensorMetadata(name: "Heatsink Proximity 2", group: .board),
        "TH2P": SensorMetadata(name: "Heatsink Proximity 3", group: .board),
        "TN0D": SensorMetadata(name: "Northbridge Diode", group: .board),
        "TN0P": SensorMetadata(name: "Northbridge Proximity", group: .board),
        "TP0P": SensorMetadata(name: "Power Supply Proximity", group: .power),
        "Tp0P": SensorMetadata(name: "Power Supply Proximity", group: .power),

        "TM0P": SensorMetadata(name: "Memory Proximity", group: .memory),
        "TM0S": SensorMetadata(name: "Memory Slot", group: .memory),
        "TM1P": SensorMetadata(name: "Memory Proximity 2", group: .memory),
        "TM1S": SensorMetadata(name: "Memory Slot 2", group: .memory),

        "TS0P": SensorMetadata(name: "Palm Rest", group: .board),
        "TS1P": SensorMetadata(name: "Palm Rest 2", group: .board),
        "TD0D": SensorMetadata(name: "Drive Bay", group: .storage),
        "TD0P": SensorMetadata(name: "Drive Proximity", group: .storage),

        "TW0P": SensorMetadata(name: "Wireless Proximity", group: .wireless),
        "TW1P": SensorMetadata(name: "Wireless Proximity 2", group: .wireless)
    ]
}
