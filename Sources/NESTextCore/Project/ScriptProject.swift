import Foundation

public struct ScriptEntryRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let key: String
    public var editedText: String
    public var notes: String

    public init(id: UUID, key: String, editedText: String, notes: String = "") {
        self.id = id
        self.key = key
        self.editedText = editedText
        self.notes = notes
    }
}

public struct ScriptProject: Codable, Equatable, Sendable {
    public let romURL: URL
    public let gameDefinitionID: String
    public var entries: [ScriptEntryRecord]
    public var notes: [String: String]

    public init(romURL: URL, gameDefinitionID: String, entries: [ScriptEntryRecord], notes: [String: String]) {
        self.romURL = romURL
        self.gameDefinitionID = gameDefinitionID
        self.entries = entries
        self.notes = notes
    }
}
