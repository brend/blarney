import Foundation
import NESTextCore

final class ScriptTransferService: ScriptTransferServing {
    func exportEntries(_ entries: [ScriptEntryRecord], as format: ScriptTransferFormat) throws -> Data {
        switch format {
        case .json:
            return try exportJSON(entries)
        case .csv:
            return exportCSV(entries)
        }
    }

    func importEntries(from data: Data, format: ScriptTransferFormat) throws -> [ScriptEntryRecord] {
        switch format {
        case .json:
            return try importJSON(from: data)
        case .csv:
            return try importCSV(from: data)
        }
    }

    private func exportJSON(_ entries: [ScriptEntryRecord]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(JSONPayload(entries: entries))
    }

    private func importJSON(from data: Data) throws -> [ScriptEntryRecord] {
        let decoder = JSONDecoder()
        if let payload = try? decoder.decode(JSONPayload.self, from: data) {
            return payload.entries
        }
        if let bareEntries = try? decoder.decode([ScriptEntryRecord].self, from: data) {
            return bareEntries
        }
        throw NESTextError.validationFailure("Script JSON must be either {\"entries\": [...]} or an array of entry objects")
    }

    private func exportCSV(_ entries: [ScriptEntryRecord]) -> Data {
        let header = ["id", "key", "editedText", "notes"]
        var lines: [String] = [header.map(escapeCSVField).joined(separator: ",")]
        lines.append(contentsOf: entries.map { entry in
            [
                entry.id.uuidString,
                entry.key,
                entry.editedText,
                entry.notes
            ]
            .map(escapeCSVField)
            .joined(separator: ",")
        })

        let content = lines.joined(separator: "\n")
        return Data(content.utf8)
    }

    private func importCSV(from data: Data) throws -> [ScriptEntryRecord] {
        guard let content = String(data: data, encoding: .utf8) else {
            throw NESTextError.validationFailure("Script CSV must be UTF-8 encoded")
        }

        let rows = try parseCSV(content)
        guard let headerRow = rows.first else { return [] }

        let indexByColumn = Dictionary(
            uniqueKeysWithValues: headerRow.enumerated().map { offset, column in
                (column.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), offset)
            }
        )

        guard let keyIndex = indexByColumn["key"],
              let editedIndex = indexByColumn["editedtext"] else {
            throw NESTextError.validationFailure("CSV header must include key and editedText columns")
        }

        let idIndex = indexByColumn["id"]
        let notesIndex = indexByColumn["notes"]

        var imported: [ScriptEntryRecord] = []
        for row in rows.dropFirst() {
            let key = value(at: keyIndex, in: row).trimmingCharacters(in: .whitespacesAndNewlines)
            if key.isEmpty {
                continue
            }

            let editedText = value(at: editedIndex, in: row)
            let notes = value(at: notesIndex, in: row)
            let id: UUID
            if let idIndex {
                let idText = value(at: idIndex, in: row).trimmingCharacters(in: .whitespacesAndNewlines)
                id = UUID(uuidString: idText) ?? UUID()
            } else {
                id = UUID()
            }

            imported.append(ScriptEntryRecord(id: id, key: key, editedText: editedText, notes: notes))
        }

        return imported
    }

    private func value(at index: Int?, in row: [String]) -> String {
        guard let index, index >= 0, index < row.count else {
            return ""
        }
        return row[index]
    }

    private func escapeCSVField(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") || field.contains("\r") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }

    private func parseCSV(_ content: String) throws -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var isInQuotes = false

        var index = content.startIndex
        while index < content.endIndex {
            let character = content[index]

            if isInQuotes {
                if character == "\"" {
                    let nextIndex = content.index(after: index)
                    if nextIndex < content.endIndex, content[nextIndex] == "\"" {
                        currentField.append("\"")
                        index = nextIndex
                    } else {
                        isInQuotes = false
                    }
                } else {
                    currentField.append(character)
                }
            } else {
                switch character {
                case "\"":
                    isInQuotes = true
                case ",":
                    currentRow.append(currentField)
                    currentField = ""
                case "\n":
                    currentRow.append(currentField)
                    rows.append(currentRow)
                    currentRow = []
                    currentField = ""
                case "\r":
                    break
                default:
                    currentField.append(character)
                }
            }

            index = content.index(after: index)
        }

        if isInQuotes {
            throw NESTextError.validationFailure("Malformed CSV: unclosed quoted field")
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField)
            rows.append(currentRow)
        }

        if rows.count == 1 && rows[0].count == 1 && rows[0][0].isEmpty {
            return []
        }

        return rows
    }
}

private struct JSONPayload: Codable {
    let entries: [ScriptEntryRecord]
}
