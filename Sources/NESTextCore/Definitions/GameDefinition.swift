import Foundation

public struct GameDefinition: Codable, Equatable {
    public let id: String
    public let title: String
    public let romFingerprint: ROMFingerprint?
    public let textTables: [TableDefinition]
    public let textRegions: [TextRegionDefinition]
    public let pointerTables: [PointerTableDefinition]
    public let extractionPlans: [ExtractionPlanDefinition]
    public let reinsertionPlans: [ReinsertionPlanDefinition]
    public let fontDefinition: FontDefinition?

    public init(
        id: String,
        title: String,
        romFingerprint: ROMFingerprint?,
        textTables: [TableDefinition],
        textRegions: [TextRegionDefinition],
        pointerTables: [PointerTableDefinition],
        extractionPlans: [ExtractionPlanDefinition],
        reinsertionPlans: [ReinsertionPlanDefinition],
        fontDefinition: FontDefinition?
    ) {
        self.id = id
        self.title = title
        self.romFingerprint = romFingerprint
        self.textTables = textTables
        self.textRegions = textRegions
        self.pointerTables = pointerTables
        self.extractionPlans = extractionPlans
        self.reinsertionPlans = reinsertionPlans
        self.fontDefinition = fontDefinition
    }
}

public struct ROMFingerprint: Codable, Equatable {
    public let prgCrc32: UInt32?
    public let fullSha256: String?
    public let expectedMapper: Int?
    public let expectedPRGSize: Int?

    public init(prgCrc32: UInt32?, fullSha256: String?, expectedMapper: Int?, expectedPRGSize: Int?) {
        self.prgCrc32 = prgCrc32
        self.fullSha256 = fullSha256
        self.expectedMapper = expectedMapper
        self.expectedPRGSize = expectedPRGSize
    }

    public func matches(_ fingerprint: ROMFingerprintInfo) -> Bool {
        if let expectedMapper, expectedMapper != fingerprint.mapper { return false }
        if let expectedPRGSize, expectedPRGSize != fingerprint.prgSize { return false }
        if let prgCrc32, prgCrc32 != fingerprint.prgCRC32 { return false }
        if let fullSha256, fullSha256.caseInsensitiveCompare(fingerprint.fullSHA256) != .orderedSame { return false }
        return true
    }
}

public struct TableDefinition: Codable, Equatable {
    public let id: String
    public let type: String
    public let resource: String

    public init(id: String, type: String, resource: String) {
        self.id = id
        self.type = type
        self.resource = resource
    }
}

public struct TextRegionDefinition: Codable, Equatable {
    public let id: String
    public let name: String
    public let bank: Int?
    public let offsetStart: Int
    public let offsetEnd: Int
    public let terminationMode: TerminationMode
    public let pointerTableID: String?

    public init(
        id: String,
        name: String,
        bank: Int?,
        offsetStart: Int,
        offsetEnd: Int,
        terminationMode: TerminationMode,
        pointerTableID: String?
    ) {
        self.id = id
        self.name = name
        self.bank = bank
        self.offsetStart = offsetStart
        self.offsetEnd = offsetEnd
        self.terminationMode = terminationMode
        self.pointerTableID = pointerTableID
    }

    public var offsetRange: Range<Int> {
        offsetStart..<offsetEnd
    }
}

public enum TerminationMode: Codable, Equatable {
    case fixedLength(length: Int)
    case terminated(byte: UInt8)
    case bitmaskTerminated(mask: UInt8, value: UInt8)
    case custom

    private enum CodingKeys: String, CodingKey {
        case type
        case length
        case byte
        case mask
        case value
    }

    private enum Kind: String, Codable {
        case fixedLength
        case terminated
        case bitmaskTerminated
        case custom
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(Kind.self, forKey: .type)
        switch kind {
        case .fixedLength:
            let length = try container.decode(Int.self, forKey: .length)
            self = .fixedLength(length: length)
        case .terminated:
            let rawByte = try decodeFlexibleByte(from: container, forKey: .byte)
            self = .terminated(byte: rawByte)
        case .bitmaskTerminated:
            let mask = try decodeFlexibleByte(from: container, forKey: .mask)
            let value = try decodeFlexibleByte(from: container, forKey: .value)
            self = .bitmaskTerminated(mask: mask, value: value)
        case .custom:
            self = .custom
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .fixedLength(let length):
            try container.encode(Kind.fixedLength, forKey: .type)
            try container.encode(length, forKey: .length)
        case .terminated(let byte):
            try container.encode(Kind.terminated, forKey: .type)
            try container.encode(byte, forKey: .byte)
        case .bitmaskTerminated(let mask, let value):
            try container.encode(Kind.bitmaskTerminated, forKey: .type)
            try container.encode(mask, forKey: .mask)
            try container.encode(value, forKey: .value)
        case .custom:
            try container.encode(Kind.custom, forKey: .type)
        }
    }
}

public struct PointerTableDefinition: Codable, Equatable {
    public let id: String
    public let locationStart: Int
    public let locationEnd: Int
    public let pointerSize: Int
    public let baseAddress: UInt16
    public let bankMode: PointerBankMode
    public let entryCount: Int

    public init(
        id: String,
        locationStart: Int,
        locationEnd: Int,
        pointerSize: Int,
        baseAddress: UInt16,
        bankMode: PointerBankMode,
        entryCount: Int
    ) {
        self.id = id
        self.locationStart = locationStart
        self.locationEnd = locationEnd
        self.pointerSize = pointerSize
        self.baseAddress = baseAddress
        self.bankMode = bankMode
        self.entryCount = entryCount
    }

    public var location: Range<Int> {
        locationStart..<locationEnd
    }
}

public enum PointerBankMode: Codable, Equatable {
    case fixed(bank: Int)
    case sameAsRegion
    case explicit([Int])

    private enum CodingKeys: String, CodingKey {
        case type
        case bank
        case banks
    }

    private enum Kind: String, Codable {
        case fixed
        case sameAsRegion
        case explicit
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(Kind.self, forKey: .type)

        switch kind {
        case .fixed:
            self = .fixed(bank: try container.decode(Int.self, forKey: .bank))
        case .sameAsRegion:
            self = .sameAsRegion
        case .explicit:
            self = .explicit(try container.decode([Int].self, forKey: .banks))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .fixed(let bank):
            try container.encode(Kind.fixed, forKey: .type)
            try container.encode(bank, forKey: .bank)
        case .sameAsRegion:
            try container.encode(Kind.sameAsRegion, forKey: .type)
        case .explicit(let banks):
            try container.encode(Kind.explicit, forKey: .type)
            try container.encode(banks, forKey: .banks)
        }
    }
}

public struct ExtractionPlanDefinition: Codable, Equatable {
    public let id: String
    public let regionID: String
    public let tableID: String
    public let mode: String

    public init(id: String, regionID: String, tableID: String, mode: String) {
        self.id = id
        self.regionID = regionID
        self.tableID = tableID
        self.mode = mode
    }
}

public struct ReinsertionPlanDefinition: Codable, Equatable {
    public let id: String
    public let regionID: String
    public let strategy: ReinsertionStrategy

    public init(id: String, regionID: String, strategy: ReinsertionStrategy) {
        self.id = id
        self.regionID = regionID
        self.strategy = strategy
    }
}

public struct FontDefinition: Codable, Equatable {
    public let id: String
    public let resource: String

    public init(id: String, resource: String) {
        self.id = id
        self.resource = resource
    }
}

public extension GameDefinition {
    func tableDefinition(id: String) -> TableDefinition? {
        textTables.first { $0.id == id }
    }

    func regionDefinition(id: String) -> TextRegionDefinition? {
        textRegions.first { $0.id == id }
    }

    func pointerTableDefinition(id: String) -> PointerTableDefinition? {
        pointerTables.first { $0.id == id }
    }

    func reinsertionPlan(forRegionID regionID: String) -> ReinsertionPlanDefinition? {
        reinsertionPlans.first { $0.regionID == regionID }
    }
}

private func decodeFlexibleByte<C: KeyedDecodingContainerProtocol>(from container: C, forKey key: C.Key) throws -> UInt8 {
    if let intValue = try? container.decode(Int.self, forKey: key) {
        guard (0...255).contains(intValue) else {
            throw NESTextError.invalidDefinition("Byte out of range: \(intValue)")
        }
        return UInt8(intValue)
    }

    let stringValue = try container.decode(String.self, forKey: key)
    let clean = stringValue
        .replacingOccurrences(of: "0x", with: "")
        .replacingOccurrences(of: "$", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    guard let byte = UInt8(clean, radix: 16) else {
        throw NESTextError.invalidDefinition("Invalid hex byte: \(stringValue)")
    }
    return byte
}
