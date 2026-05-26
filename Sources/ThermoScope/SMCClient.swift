import Foundation
import IOKit

enum SMCError: LocalizedError {
    case serviceUnavailable
    case openFailed(kern_return_t)
    case callFailed(kern_return_t)
    case keyNotFound(String)
    case invalidValue(String)

    var errorDescription: String? {
        switch self {
        case .serviceUnavailable:
            return "AppleSMC service is not available on this Mac."
        case .openFailed(let code):
            return "Unable to open AppleSMC connection (\(code))."
        case .callFailed(let code):
            return "AppleSMC call failed (\(code))."
        case .keyNotFound(let key):
            return "SMC key \(key) was not found."
        case .invalidValue(let key):
            return "SMC key \(key) returned an unsupported value."
        }
    }
}

struct SMCRawValue {
    let key: String
    let dataSize: UInt32
    let dataType: String
    let bytes: [UInt8]

    var number: Double? {
        SMCDecoder.decodeNumber(type: dataType, bytes: bytes)
    }

    var string: String? {
        let text = bytes
            .prefix(Int(dataSize))
            .filter { $0 >= 32 && $0 < 127 }
            .map { Character(UnicodeScalar($0)) }
        let value = String(text).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}

final class SMCClient {
    private let connection: io_connect_t
    private var cachedTemperatureKeys: [String]?

    init() throws {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else {
            throw SMCError.serviceUnavailable
        }
        defer { IOObjectRelease(service) }

        var connection: io_connect_t = 0
        let result = IOServiceOpen(service, mach_task_self_, 0, &connection)
        guard result == KERN_SUCCESS else {
            throw SMCError.openFailed(result)
        }
        self.connection = connection
    }

    deinit {
        IOServiceClose(connection)
    }

    func readTemperatureSensors() throws -> [TemperatureSensor] {
        let keys = try temperatureKeys()
        let now = Date()

        return keys.compactMap { key in
            guard let value = try? readValue(for: key),
                  let celsius = value.number,
                  (5...130).contains(celsius)
            else {
                return nil
            }

            let metadata = SensorCatalog.metadata(for: key)
            return TemperatureSensor(
                id: "smc-\(key)",
                key: key,
                name: metadata.name,
                group: metadata.group,
                celsius: celsius,
                dataType: value.dataType.trimmingCharacters(in: .whitespaces),
                source: "AppleSMC",
                updatedAt: now
            )
        }
        .sorted {
            if $0.group == $1.group {
                return $0.name < $1.name
            }
            return $0.group < $1.group
        }
    }

    func readFans() -> [FanSensor] {
        guard let countValue = try? readValue(for: "FNum"),
              let count = countValue.number
        else {
            return []
        }

        let fanCount = max(0, min(8, Int(count.rounded())))
        guard fanCount > 0 else { return [] }

        return (0..<fanCount).compactMap { index in
            let prefix = "F\(index)"
            guard let actual = try? readValue(for: "\(prefix)Ac").number else {
                return nil
            }

            let minimum = try? readValue(for: "\(prefix)Mn").number
            let maximum = try? readValue(for: "\(prefix)Mx").number
            let name = (try? readValue(for: "\(prefix)ID").string) ?? "Fan \(index + 1)"

            return FanSensor(
                id: prefix,
                name: name,
                rpm: actual,
                minimumRPM: minimum,
                maximumRPM: maximum
            )
        }
    }

    func diagnosticValue(for key: String) throws -> SMCRawValue {
        try readValue(for: key)
    }

    private func temperatureKeys() throws -> [String] {
        if let cachedTemperatureKeys {
            return cachedTemperatureKeys
        }

        var keys = try discoverTemperatureKeys()
        if keys.isEmpty {
            keys = fallbackTemperatureKeys.filter { (try? readValue(for: $0).number) != nil }
        }

        cachedTemperatureKeys = keys
        return keys
    }

    private func discoverTemperatureKeys() throws -> [String] {
        guard let keyCount = try readValue(for: "#KEY").number else {
            return []
        }

        let count = max(0, min(10_000, Int(keyCount.rounded())))
        var discovered: [String] = []

        for index in 0..<count {
            guard let key = try? keyAtIndex(UInt32(index)),
                  key.hasPrefix("T"),
                  key.count == 4,
                  let value = try? readValue(for: key),
                  let number = value.number,
                  (5...130).contains(number)
            else {
                continue
            }
            discovered.append(key)
        }

        var preferredKeys: [String: String] = [:]
        for key in discovered {
            let normalized = key.uppercased()
            guard let current = preferredKeys[normalized] else {
                preferredKeys[normalized] = key
                continue
            }

            if key == normalized || uppercaseScore(key) > uppercaseScore(current) {
                preferredKeys[normalized] = key
            }
        }

        return preferredKeys.values.sorted()
    }

    private func keyAtIndex(_ index: UInt32) throws -> String {
        var input = SMCKeyData()
        input.data8 = SMCCommand.readIndex.rawValue
        input.data32 = index

        let output = try call(input)
        return SMCDecoder.string(fromKeyCode: output.key)
    }

    private func readValue(for key: String) throws -> SMCRawValue {
        let keyCode = SMCDecoder.keyCode(from: key)
        let keyInfo = try readKeyInfo(keyCode: keyCode, keyName: key)

        var input = SMCKeyData()
        input.key = keyCode
        input.keyInfo = keyInfo
        input.data8 = SMCCommand.readBytes.rawValue

        let output = try call(input)
        let bytes = SMCDecoder.bytes(from: output.bytes, count: Int(keyInfo.dataSize))

        return SMCRawValue(
            key: key,
            dataSize: keyInfo.dataSize,
            dataType: SMCDecoder.string(fromKeyCode: keyInfo.dataType),
            bytes: bytes
        )
    }

    private func readKeyInfo(keyCode: UInt32, keyName: String) throws -> SMCKeyInfo {
        var input = SMCKeyData()
        input.key = keyCode
        input.data8 = SMCCommand.readKeyInfo.rawValue

        let output = try call(input)
        guard output.result == 0 else {
            throw SMCError.keyNotFound(keyName)
        }
        return output.keyInfo
    }

    private func call(_ input: SMCKeyData) throws -> SMCKeyData {
        var mutableInput = input
        var output = SMCKeyData()
        var outputSize = MemoryLayout<SMCKeyData>.stride

        let result = withUnsafePointer(to: &mutableInput) { inputPointer in
            withUnsafeMutablePointer(to: &output) { outputPointer in
                IOConnectCallStructMethod(
                    connection,
                    UInt32(SMCMethod.handleYPCEvent.rawValue),
                    inputPointer,
                    MemoryLayout<SMCKeyData>.stride,
                    outputPointer,
                    &outputSize
                )
            }
        }

        guard result == KERN_SUCCESS else {
            throw SMCError.callFailed(result)
        }
        return output
    }

    private let fallbackTemperatureKeys = [
        "TA0P", "TA1P",
        "TC0P", "TC0E", "TC0D", "TC0H",
        "TC1C", "TC2C", "TC3C", "TC4C", "TC5C", "TC6C", "TC7C", "TC8C", "TC9C",
        "TG0P", "TG0D", "TG0H", "TG1P", "TG1D",
        "TB0T", "TB1T", "TB2T", "TB3T",
        "TH0P", "TH1P", "TH2P", "TN0D", "TN0P",
        "TP0P", "Tp0P",
        "TM0P", "TM0S", "TM1P", "TM1S",
        "TS0P", "TS1P", "TD0D", "TD0P",
        "TW0P", "TW1P"
    ]

    private func uppercaseScore(_ key: String) -> Int {
        key.filter { $0.isUppercase }.count
    }
}

private enum SMCMethod: Int {
    case handleYPCEvent = 2
}

private enum SMCCommand: UInt8 {
    case readBytes = 5
    case readIndex = 8
    case readKeyInfo = 9
}

private struct SMCVersion {
    var major: UInt8 = 0
    var minor: UInt8 = 0
    var build: UInt8 = 0
    var reserved: UInt8 = 0
    var release: UInt16 = 0
    var padding: UInt16 = 0
}

private struct SMCPLimitData {
    var version: UInt16 = 0
    var length: UInt16 = 0
    var cpuPLimit: UInt32 = 0
    var gpuPLimit: UInt32 = 0
    var memPLimit: UInt32 = 0
}

private struct SMCKeyInfo {
    var dataSize: UInt32 = 0
    var dataType: UInt32 = 0
    var dataAttributes: UInt8 = 0
    var padding0: UInt8 = 0
    var padding1: UInt8 = 0
    var padding2: UInt8 = 0
}

private struct SMCKeyData {
    var key: UInt32 = 0
    var vers = SMCVersion()
    var pLimitData = SMCPLimitData()
    var keyInfo = SMCKeyInfo()
    var result: UInt8 = 0
    var status: UInt8 = 0
    var data8: UInt8 = 0
    var padding: UInt8 = 0
    var data32: UInt32 = 0
    var bytes: SMCByteBuffer = SMCByteBuffer()
}

private struct SMCByteBuffer {
    var b0: UInt8 = 0
    var b1: UInt8 = 0
    var b2: UInt8 = 0
    var b3: UInt8 = 0
    var b4: UInt8 = 0
    var b5: UInt8 = 0
    var b6: UInt8 = 0
    var b7: UInt8 = 0
    var b8: UInt8 = 0
    var b9: UInt8 = 0
    var b10: UInt8 = 0
    var b11: UInt8 = 0
    var b12: UInt8 = 0
    var b13: UInt8 = 0
    var b14: UInt8 = 0
    var b15: UInt8 = 0
    var b16: UInt8 = 0
    var b17: UInt8 = 0
    var b18: UInt8 = 0
    var b19: UInt8 = 0
    var b20: UInt8 = 0
    var b21: UInt8 = 0
    var b22: UInt8 = 0
    var b23: UInt8 = 0
    var b24: UInt8 = 0
    var b25: UInt8 = 0
    var b26: UInt8 = 0
    var b27: UInt8 = 0
    var b28: UInt8 = 0
    var b29: UInt8 = 0
    var b30: UInt8 = 0
    var b31: UInt8 = 0
}

private enum SMCDecoder {
    static func keyCode(from key: String) -> UInt32 {
        key.utf8.prefix(4).reduce(UInt32(0)) { partial, byte in
            (partial << 8) + UInt32(byte)
        }
    }

    static func string(fromKeyCode code: UInt32) -> String {
        let bytes = [
            UInt8((code >> 24) & 0xff),
            UInt8((code >> 16) & 0xff),
            UInt8((code >> 8) & 0xff),
            UInt8(code & 0xff)
        ]
        return String(bytes: bytes, encoding: .ascii) ?? "????"
    }

    static func bytes(from buffer: SMCByteBuffer, count: Int) -> [UInt8] {
        var copy = buffer
        return withUnsafeBytes(of: &copy) { rawBuffer in
            Array(rawBuffer.prefix(max(0, min(32, count))))
        }
    }

    static func decodeNumber(type: String, bytes: [UInt8]) -> Double? {
        guard !bytes.isEmpty else { return nil }

        switch type {
        case "sp78":
            guard bytes.count >= 2 else { return nil }
            let raw = UInt16(bytes[0]) << 8 | UInt16(bytes[1])
            return Double(Int16(bitPattern: raw)) / 256.0
        case "flt ":
            guard bytes.count >= 4 else { return nil }
            let raw = UInt32(bytes[0]) << 24 | UInt32(bytes[1]) << 16 | UInt32(bytes[2]) << 8 | UInt32(bytes[3])
            return Double(Float(bitPattern: raw))
        case "ui8 ", "ui8":
            return Double(bytes[0])
        case "ui16":
            guard bytes.count >= 2 else { return nil }
            return Double(UInt16(bytes[0]) << 8 | UInt16(bytes[1]))
        case "ui32":
            guard bytes.count >= 4 else { return nil }
            return Double(UInt32(bytes[0]) << 24 | UInt32(bytes[1]) << 16 | UInt32(bytes[2]) << 8 | UInt32(bytes[3]))
        case "si16":
            guard bytes.count >= 2 else { return nil }
            let raw = UInt16(bytes[0]) << 8 | UInt16(bytes[1])
            return Double(Int16(bitPattern: raw))
        default:
            if type.hasPrefix("fp") || type.hasPrefix("fpe") {
                return decodeFixedPoint(type: type, bytes: bytes)
            }
            return nil
        }
    }

    private static func decodeFixedPoint(type: String, bytes: [UInt8]) -> Double? {
        guard bytes.count >= 2, let fractionalBits = fractionalBitCount(from: type) else {
            return nil
        }

        let raw = UInt16(bytes[0]) << 8 | UInt16(bytes[1])
        return Double(raw) / Double(1 << fractionalBits)
    }

    private static func fractionalBitCount(from type: String) -> Int? {
        guard let last = type.last else { return nil }
        if let value = last.hexDigitValue {
            return value
        }
        return nil
    }
}
