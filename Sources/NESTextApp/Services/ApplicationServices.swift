import Foundation
import NESTextCore
import NESTextDefinitions

protocol ROMImportServing {
    func importROM(from url: URL) throws -> NESRom
}

protocol DefinitionServing {
    func loadBundledDefinitions() throws -> [GameDefinition]
    func matchDefinition(for rom: NESRom, candidates: [GameDefinition]) -> DefinitionService.MatchResult?
    func loadTable(_ tableDefinition: TableDefinition) throws -> TextTable
    func validate(_ definition: GameDefinition) throws
}

protocol ExtractionServing {
    func extract(rom: NESRom, definition: GameDefinition, tableProvider: (TableDefinition) throws -> TextTable) throws -> ExtractedScript
}

protocol ValidationServing {
    func validateEntries(_ entries: [ScriptEntry], definition: GameDefinition, tableProvider: (TableDefinition) throws -> TextTable) -> [ValidationIssue]
}

protocol ReinsertionServing {
    func reinsert(rom: NESRom, script: ExtractedScript, definition: GameDefinition, tableProvider: (TableDefinition) throws -> TextTable) -> ReinsertionReport
}

protocol PatchExportServing {
    func exportIPS(original: NESRom, modified: NESRom) throws -> Data
}

enum ScriptTransferFormat: String {
    case json
    case csv

    static func from(url: URL) throws -> ScriptTransferFormat {
        switch url.pathExtension.lowercased() {
        case "json":
            return .json
        case "csv":
            return .csv
        default:
            throw NESTextError.validationFailure("Unsupported script format: .\(url.pathExtension)")
        }
    }
}

protocol ScriptTransferServing {
    func exportEntries(_ entries: [ScriptEntryRecord], as format: ScriptTransferFormat) throws -> Data
    func importEntries(from data: Data, format: ScriptTransferFormat) throws -> [ScriptEntryRecord]
}

final class ROMImportService: ROMImportServing {
    func importROM(from url: URL) throws -> NESRom {
        try ROMLoader.load(url: url)
    }
}

final class GameDefinitionService: DefinitionServing {
    private let definitionService = DefinitionService()

    func loadBundledDefinitions() throws -> [GameDefinition] {
        try definitionService.loadBundledDefinitions()
    }

    func matchDefinition(for rom: NESRom, candidates: [GameDefinition]) -> DefinitionService.MatchResult? {
        definitionService.matchDefinition(for: rom, candidates: candidates)
    }

    func loadTable(_ tableDefinition: TableDefinition) throws -> TextTable {
        try definitionService.loadTable(for: tableDefinition)
    }

    func validate(_ definition: GameDefinition) throws {
        try definitionService.validate(definition: definition)
    }
}

final class ExtractionOrchestrator: ExtractionServing {
    private let extraction = NESTextCore.ExtractionService()

    func extract(
        rom: NESRom,
        definition: GameDefinition,
        tableProvider: (TableDefinition) throws -> TextTable
    ) throws -> ExtractedScript {
        try extraction.extract(rom: rom, definition: definition, tableProvider: tableProvider)
    }
}

final class ValidationOrchestrator: ValidationServing {
    private let validator = NESTextCore.ValidationService()

    func validateEntries(
        _ entries: [ScriptEntry],
        definition: GameDefinition,
        tableProvider: (TableDefinition) throws -> TextTable
    ) -> [ValidationIssue] {
        validator.validateEntries(entries, definition: definition, tableProvider: tableProvider)
    }
}

final class ReinsertionOrchestrator: ReinsertionServing {
    private let reinserter = NESTextCore.ReinsertionService()

    func reinsert(
        rom: NESRom,
        script: ExtractedScript,
        definition: GameDefinition,
        tableProvider: (TableDefinition) throws -> TextTable
    ) -> ReinsertionReport {
        reinserter.reinsert(rom: rom, script: script, definition: definition, tableProvider: tableProvider)
    }
}

final class PatchExportOrchestrator: PatchExportServing {
    private let patchExporter = NESTextCore.PatchExportService()

    func exportIPS(original: NESRom, modified: NESRom) throws -> Data {
        try patchExporter.exportIPS(original: original, modified: modified)
    }
}
