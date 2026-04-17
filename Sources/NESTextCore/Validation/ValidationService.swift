import Foundation

public final class ValidationService {
    public init() {}

    public func validateEntries(
        _ entries: [ScriptEntry],
        definition: GameDefinition,
        tableProvider: (TableDefinition) throws -> TextTable
    ) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []

        for entry in entries {
            guard let tableDef = definition.tableDefinition(id: entry.tableID) else {
                issues.append(ValidationIssue(entryID: entry.id, message: "Missing table \(entry.tableID)", severity: .error))
                continue
            }

            do {
                let table = try tableProvider(tableDef)
                let strategy = definition.reinsertionPlan(forRegionID: entry.regionID)?.strategy ?? .fixedLength
                issues.append(contentsOf: validateEntry(entry, table: table, strategy: strategy))
            } catch {
                issues.append(ValidationIssue(entryID: entry.id, message: error.localizedDescription, severity: .error))
            }
        }

        return issues
    }

    public func validateEntry(
        _ entry: ScriptEntry,
        table: TextTable,
        strategy: ReinsertionStrategy
    ) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []
        let codec = DefaultTextCodec(table: table)

        let encoded: [UInt8]
        do {
            encoded = try codec.encode(entry.editedTokens)
        } catch {
            issues.append(ValidationIssue(entryID: entry.id, message: error.localizedDescription, severity: .error))
            return issues
        }

        let encodedLengthForWrite: Int
        switch entry.terminationMode {
        case .fixedLength:
            encodedLengthForWrite = encoded.count
        case .terminated:
            encodedLengthForWrite = encoded.count + 1
        case .custom:
            issues.append(ValidationIssue(entryID: entry.id, message: "Custom termination mode is unsupported in v1", severity: .error))
            return issues
        }

        if strategy == .fixedLength {
            if encodedLengthForWrite > entry.sourceLength {
                issues.append(
                    ValidationIssue(
                        entryID: entry.id,
                        message: "Text too long: \(encodedLengthForWrite) bytes, slot allows \(entry.sourceLength)",
                        severity: .error
                    )
                )
            }
        }

        if encoded.isEmpty {
            issues.append(ValidationIssue(entryID: entry.id, message: "Entry encodes to zero bytes", severity: .warning))
        }

        return issues
    }
}
