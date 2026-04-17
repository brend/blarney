import Foundation

public enum TableLoader {
    public static func load(from data: Data) throws -> TextTable {
        let decoder = JSONDecoder()
        let raw = try decoder.decode(RawTextTable.self, from: data)

        let mappings = try raw.mappings.map { item in
            TableMapping(
                pattern: BytePattern(bytes: try parseBytes(item.bytes)),
                value: item.value
            )
        }

        let controlCodes = try (raw.controlCodes ?? []).map { item in
            ControlCodeDefinition(
                name: item.name,
                bytes: try parseBytes(item.bytes),
                parameterLength: item.parameterLength ?? 0
            )
        }

        let terminator = try parseByte(raw.terminator)

        return TextTable(
            id: raw.id,
            mappings: mappings,
            controlCodes: controlCodes,
            terminator: terminator
        )
    }

    public static func load(url: URL) throws -> TextTable {
        let data = try Data(contentsOf: url)
        return try load(from: data)
    }
}

private struct RawTextTable: Codable {
    let id: String
    let terminator: RawByte
    let mappings: [RawMapping]
    let controlCodes: [RawControlCode]?
}

private struct RawMapping: Codable {
    let bytes: [RawByte]
    let value: String
}

private struct RawControlCode: Codable {
    let name: String
    let bytes: [RawByte]
    let parameterLength: Int?
}

private enum RawByte: Codable {
    case int(Int)
    case string(String)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Int.self) {
            self = .int(value)
            return
        }
        self = .string(try container.decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let value):
            try container.encode(value)
        case .string(let value):
            try container.encode(value)
        }
    }
}

private func parseBytes(_ bytes: [RawByte]) throws -> [UInt8] {
    try bytes.map(parseByte)
}

private func parseByte(_ value: RawByte) throws -> UInt8 {
    switch value {
    case .int(let intValue):
        guard (0...255).contains(intValue) else {
            throw NESTextError.invalidDefinition("Byte out of range: \(intValue)")
        }
        return UInt8(intValue)
    case .string(let stringValue):
        let clean = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "0x", with: "")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard let byte = UInt8(clean, radix: 16) else {
            throw NESTextError.invalidDefinition("Invalid hex byte '\(stringValue)'")
        }
        return byte
    }
}
