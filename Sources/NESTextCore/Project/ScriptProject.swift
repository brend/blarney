import Foundation

public struct BrowserQueryState: Codable, Equatable, Sendable {
    public var selectedGroupID: String?
    public var selectedEntryID: UUID?
    public var searchText: String
    public var showEntriesWithIssuesOnly: Bool
    public var issueFilter: String

    public init(
        selectedGroupID: String?,
        selectedEntryID: UUID?,
        searchText: String,
        showEntriesWithIssuesOnly: Bool,
        issueFilter: String
    ) {
        self.selectedGroupID = selectedGroupID
        self.selectedEntryID = selectedEntryID
        self.searchText = searchText
        self.showEntriesWithIssuesOnly = showEntriesWithIssuesOnly
        self.issueFilter = issueFilter
    }
}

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
    public var browserState: BrowserQueryState?

    public init(
        romURL: URL,
        gameDefinitionID: String,
        entries: [ScriptEntryRecord],
        notes: [String: String],
        browserState: BrowserQueryState? = nil
    ) {
        self.romURL = romURL
        self.gameDefinitionID = gameDefinitionID
        self.entries = entries
        self.notes = notes
        self.browserState = browserState
    }
}
