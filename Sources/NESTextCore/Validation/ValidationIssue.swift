import Foundation

public struct ValidationIssue: Identifiable, Equatable {
    public enum Severity: String, Codable {
        case info
        case warning
        case error
    }

    public let id: UUID
    public let entryID: UUID?
    public let message: String
    public let severity: Severity

    public init(id: UUID = UUID(), entryID: UUID?, message: String, severity: Severity) {
        self.id = id
        self.entryID = entryID
        self.message = message
        self.severity = severity
    }
}
