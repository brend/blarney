import Foundation

public struct ScriptEntry: Identifiable, Codable, Equatable {
    public let id: UUID
    public let key: String
    public let sourceBank: Int?
    public let sourceOffset: Int
    public let sourceLength: Int
    public let originalBytes: [UInt8]
    public let originalTokens: [TextToken]
    public var editedTokens: [TextToken]
    public let notes: String?
    public let tableID: String
    public let regionID: String
    public let extractionPlanID: String
    public let terminationMode: TerminationMode

    public init(
        id: UUID,
        key: String,
        sourceBank: Int?,
        sourceOffset: Int,
        sourceLength: Int,
        originalBytes: [UInt8],
        originalTokens: [TextToken],
        editedTokens: [TextToken],
        notes: String?,
        tableID: String,
        regionID: String,
        extractionPlanID: String,
        terminationMode: TerminationMode
    ) {
        self.id = id
        self.key = key
        self.sourceBank = sourceBank
        self.sourceOffset = sourceOffset
        self.sourceLength = sourceLength
        self.originalBytes = originalBytes
        self.originalTokens = originalTokens
        self.editedTokens = editedTokens
        self.notes = notes
        self.tableID = tableID
        self.regionID = regionID
        self.extractionPlanID = extractionPlanID
        self.terminationMode = terminationMode
    }
}

public struct ScriptGroup: Identifiable, Codable, Equatable {
    public let id: String
    public let name: String
    public var entries: [ScriptEntry]

    public init(id: String, name: String, entries: [ScriptEntry]) {
        self.id = id
        self.name = name
        self.entries = entries
    }
}

public struct ExtractedScript: Codable, Equatable {
    public var groups: [ScriptGroup]

    public init(groups: [ScriptGroup]) {
        self.groups = groups
    }

    public var allEntries: [ScriptEntry] {
        groups.flatMap(\.entries)
    }

    public mutating func replaceEntry(_ entry: ScriptEntry) {
        for groupIndex in groups.indices {
            if let entryIndex = groups[groupIndex].entries.firstIndex(where: { $0.id == entry.id }) {
                groups[groupIndex].entries[entryIndex] = entry
                return
            }
        }
    }
}
