import Foundation

public struct BytePattern: Hashable, Codable {
    public let bytes: [UInt8]

    public init(bytes: [UInt8]) {
        self.bytes = bytes
    }
}

public struct TableMapping: Codable, Equatable {
    public let pattern: BytePattern
    public let value: String

    public init(pattern: BytePattern, value: String) {
        self.pattern = pattern
        self.value = value
    }
}

public struct ControlCodeDefinition: Codable, Equatable {
    public let name: String
    public let bytes: [UInt8]
    public let parameterLength: Int

    public init(name: String, bytes: [UInt8], parameterLength: Int) {
        self.name = name
        self.bytes = bytes
        self.parameterLength = parameterLength
    }
}

public struct TextTable: Codable, Equatable {
    public let id: String
    public let mappings: [TableMapping]
    public let controlCodes: [ControlCodeDefinition]
    public let terminator: UInt8

    public init(id: String, mappings: [TableMapping], controlCodes: [ControlCodeDefinition], terminator: UInt8) {
        self.id = id
        self.mappings = mappings
        self.controlCodes = controlCodes
        self.terminator = terminator
    }
}

public extension TextTable {
    var decodeMappingsByLength: [TableMapping] {
        mappings.sorted { $0.pattern.bytes.count > $1.pattern.bytes.count }
    }

    var decodeControlCodesByLength: [ControlCodeDefinition] {
        controlCodes.sorted { $0.bytes.count > $1.bytes.count }
    }

    var reverseMappings: [String: BytePattern] {
        Dictionary(uniqueKeysWithValues: mappings.map { ($0.value, $0.pattern) })
    }

    var controlCodeByName: [String: ControlCodeDefinition] {
        Dictionary(uniqueKeysWithValues: controlCodes.map { ($0.name, $0) })
    }
}
