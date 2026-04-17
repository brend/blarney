import Foundation

public struct ReinsertionReport {
    public let changedEntries: [String]
    public let warnings: [String]
    public let errors: [String]
    public let outputRom: NESRom?

    public init(changedEntries: [String], warnings: [String], errors: [String], outputRom: NESRom?) {
        self.changedEntries = changedEntries
        self.warnings = warnings
        self.errors = errors
        self.outputRom = outputRom
    }
}
