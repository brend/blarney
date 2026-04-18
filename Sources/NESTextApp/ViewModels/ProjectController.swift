import Foundation
import NESTextCore

@MainActor
final class ProjectController: ObservableObject {
    @Published var project: ScriptProject?
    @Published var romInfo: ROMInfo?
    @Published var extractedScript: ExtractedScript?
    @Published var issues: [ValidationIssue] = []
    @Published var syntaxIssues: [UUID: String] = [:]
    @Published var latestReinsertionReport: ReinsertionReport?
    @Published var statusMessage: String = "Open a .nes ROM to begin."
    @Published var selectedDefinitionTitle: String?

    private let romImportService: ROMImportServing
    private let definitionService: DefinitionServing
    private let extractionService: ExtractionServing
    private let validationService: ValidationServing
    private let reinsertionService: ReinsertionServing
    private let patchExportService: PatchExportServing
    private let scriptTransferService: ScriptTransferServing

    private var currentROM: NESRom?
    private var originalROM: NESRom?
    private var currentDefinition: GameDefinition?
    private var bundledDefinitions: [GameDefinition] = []
    private var entryNotesByID: [UUID: String] = [:]

    init(
        romImportService: ROMImportServing,
        definitionService: DefinitionServing,
        extractionService: ExtractionServing,
        validationService: ValidationServing,
        reinsertionService: ReinsertionServing,
        patchExportService: PatchExportServing,
        scriptTransferService: ScriptTransferServing
    ) {
        self.romImportService = romImportService
        self.definitionService = definitionService
        self.extractionService = extractionService
        self.validationService = validationService
        self.reinsertionService = reinsertionService
        self.patchExportService = patchExportService
        self.scriptTransferService = scriptTransferService
    }

    static func live() -> ProjectController {
        ProjectController(
            romImportService: ROMImportService(),
            definitionService: GameDefinitionService(),
            extractionService: ExtractionOrchestrator(),
            validationService: ValidationOrchestrator(),
            reinsertionService: ReinsertionOrchestrator(),
            patchExportService: PatchExportOrchestrator(),
            scriptTransferService: ScriptTransferService()
        )
    }

    var groups: [ScriptGroup] {
        extractedScript?.groups ?? []
    }

    func entry(for entryID: UUID) -> ScriptEntry? {
        extractedScript?.allEntries.first(where: { $0.id == entryID })
    }

    func groupID(containing entryID: UUID) -> String? {
        extractedScript?.groups.first(where: { group in
            group.entries.contains(where: { $0.id == entryID })
        })?.id
    }

    func loadBundledDefinitionsIfNeeded() throws {
        if bundledDefinitions.isEmpty {
            bundledDefinitions = try definitionService.loadBundledDefinitions()
        }
    }

    func openROM(url: URL) {
        do {
            try loadBundledDefinitionsIfNeeded()
            let rom = try romImportService.importROM(from: url)
            guard let match = definitionService.matchDefinition(for: rom, candidates: bundledDefinitions) else {
                throw NESTextError.missingDefinition("No matching game definition for mapper \(rom.header.mapper) / PRG \(rom.header.prgRomSize)")
            }

            try definitionService.validate(match.definition)
            let script = try extractionService.extract(
                rom: rom,
                definition: match.definition,
                tableProvider: { [definitionService] in try definitionService.loadTable($0) }
            )

            currentROM = rom
            originalROM = rom
            currentDefinition = match.definition
            extractedScript = script
            romInfo = rom.info
            selectedDefinitionTitle = match.definition.title
            syntaxIssues = [:]
            latestReinsertionReport = nil
            initializeEntryNotes(from: script, project: nil)
            refreshValidation()

            project = makeProject(romURL: url, definitionID: match.definition.id)
            statusMessage = "Loaded \(url.lastPathComponent) with definition \(match.definition.id)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func editedText(for entry: ScriptEntry) -> String {
        EscapeTextSyntax.render(tokens: entry.editedTokens)
    }

    func originalText(for entry: ScriptEntry) -> String {
        EscapeTextSyntax.render(tokens: entry.originalTokens)
    }

    func notes(for entry: ScriptEntry) -> String {
        if let note = entryNotesByID[entry.id] {
            return note
        }
        return entry.notes ?? ""
    }

    func updateEntry(_ entryID: UUID, editedText: String) {
        guard var script = extractedScript,
              let definition = currentDefinition else { return }
        guard let entry = script.allEntries.first(where: { $0.id == entryID }) else { return }
        guard let tableDef = definition.tableDefinition(id: entry.tableID) else { return }

        do {
            let table = try definitionService.loadTable(tableDef)
            let tokens = try EscapeTextSyntax.parse(editedText, table: table)
            syntaxIssues.removeValue(forKey: entryID)

            var updated = entry
            updated.editedTokens = tokens
            script.replaceEntry(updated)
            extractedScript = script
            latestReinsertionReport = nil
            refreshValidation()
            project = makeProject(romURL: project?.romURL, definitionID: definition.id)
        } catch {
            syntaxIssues[entryID] = error.localizedDescription
            refreshValidation()
        }
    }

    func updateEntryNotes(_ entryID: UUID, notes: String) {
        guard let definition = currentDefinition,
              extractedScript?.allEntries.contains(where: { $0.id == entryID }) == true else {
            return
        }

        entryNotesByID[entryID] = notes
        latestReinsertionReport = nil
        project = makeProject(romURL: project?.romURL, definitionID: definition.id)
    }

    func saveModifiedROM(to url: URL) {
        do {
            guard let output = try buildModifiedROM() else {
                statusMessage = "Fix validation errors before exporting ROM."
                return
            }
            try output.rawFileData.write(to: url)
            statusMessage = "Saved modified ROM to \(url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func exportIPSPatch(to url: URL) {
        do {
            guard let originalROM,
                  let modified = try buildModifiedROM() else {
                statusMessage = "Fix validation errors before exporting patch."
                return
            }
            let patch = try patchExportService.exportIPS(original: originalROM, modified: modified)
            try patch.write(to: url)
            statusMessage = "Saved IPS patch to \(url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func runReinsertionPreflight() {
        do {
            let report = try performReinsertion()
            latestReinsertionReport = report
            if report.errors.isEmpty {
                statusMessage = "Preflight complete: \(report.changedEntries.count) changed entries, \(report.warnings.count) warnings."
            } else {
                statusMessage = "Preflight found \(report.errors.count) errors and \(report.warnings.count) warnings."
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func saveProject(to url: URL, browserState: BrowserQueryState? = nil) {
        do {
            guard let currentDefinition else {
                throw NESTextError.validationFailure("No project is loaded")
            }
            let snapshot = makeProject(
                romURL: project?.romURL ?? url,
                definitionID: currentDefinition.id,
                browserState: browserState
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: url)
            project = snapshot
            statusMessage = "Saved project to \(url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func exportScripts(to url: URL) {
        do {
            guard let definition = currentDefinition else {
                throw NESTextError.validationFailure("No script is loaded")
            }
            let format = try ScriptTransferFormat.from(url: url)
            let records = makeProject(
                romURL: project?.romURL,
                definitionID: definition.id
            ).entries
            let data = try scriptTransferService.exportEntries(records, as: format)
            try data.write(to: url)
            statusMessage = "Exported \(records.count) script entries to \(url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func importScripts(from url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let format = try ScriptTransferFormat.from(url: url)
            let imported = try scriptTransferService.importEntries(from: data, format: format)
            let report = try applyImportedEntries(imported)
            statusMessage = "Imported \(report.matched) entries from \(url.lastPathComponent)\(report.statusSuffix)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func loadProject(from url: URL) {
        do {
            try loadBundledDefinitionsIfNeeded()
            let data = try Data(contentsOf: url)
            let loadedProject = try JSONDecoder().decode(ScriptProject.self, from: data)
            guard let definition = bundledDefinitions.first(where: { $0.id == loadedProject.gameDefinitionID }) else {
                throw NESTextError.missingDefinition("Definition \(loadedProject.gameDefinitionID) is not bundled")
            }

            let rom = try romImportService.importROM(from: loadedProject.romURL)
            let script = try extractionService.extract(
                rom: rom,
                definition: definition,
                tableProvider: { [definitionService] in try definitionService.loadTable($0) }
            )

            currentROM = rom
            originalROM = rom
            currentDefinition = definition
            extractedScript = script
            romInfo = rom.info
            selectedDefinitionTitle = definition.title
            syntaxIssues = [:]
            project = loadedProject

            applyProjectEdits(loadedProject)
            latestReinsertionReport = nil
            refreshValidation()
            statusMessage = "Loaded project \(url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func applyProjectEdits(_ scriptProject: ScriptProject) {
        guard var script = extractedScript, let definition = currentDefinition else { return }

        var recordByID: [UUID: ScriptEntryRecord] = [:]
        var recordByKey: [String: ScriptEntryRecord] = [:]
        for record in scriptProject.entries {
            if recordByID[record.id] == nil {
                recordByID[record.id] = record
            }
            if recordByKey[record.key] == nil {
                recordByKey[record.key] = record
            }
        }

        var restoredNotesByID: [UUID: String] = [:]

        for entry in script.allEntries {
            let record = recordByID[entry.id] ?? recordByKey[entry.key]
            if let note = record?.notes {
                restoredNotesByID[entry.id] = note
            } else if let fallback = scriptProject.notes[entry.key] {
                restoredNotesByID[entry.id] = fallback
            } else {
                restoredNotesByID[entry.id] = entry.notes ?? ""
            }

            guard let record,
                  let tableDef = definition.tableDefinition(id: entry.tableID) else {
                continue
            }

            do {
                let table = try definitionService.loadTable(tableDef)
                let tokens = try EscapeTextSyntax.parse(record.editedText, table: table)
                var updated = entry
                updated.editedTokens = tokens
                script.replaceEntry(updated)
                syntaxIssues.removeValue(forKey: entry.id)
            } catch {
                syntaxIssues[entry.id] = "\(record.key): \(error.localizedDescription)"
            }
        }

        entryNotesByID = restoredNotesByID
        extractedScript = script
    }

    private func buildModifiedROM() throws -> NESRom? {
        let report = try performReinsertion()
        latestReinsertionReport = report
        if !report.errors.isEmpty {
            statusMessage = report.errors.joined(separator: "\n")
        }
        return report.outputRom
    }

    private func performReinsertion() throws -> ReinsertionReport {
        guard let currentROM,
              let definition = currentDefinition,
              let script = extractedScript else {
            throw NESTextError.validationFailure("No script is loaded")
        }

        refreshValidation()
        if issues.contains(where: { $0.severity == .error }) {
            throw NESTextError.validationFailure("Fix validation errors before running reinsertion preflight.")
        }

        return reinsertionService.reinsert(
            rom: currentROM,
            script: script,
            definition: definition,
            tableProvider: { [definitionService] in try definitionService.loadTable($0) }
        )
    }

    private func refreshValidation() {
        guard let definition = currentDefinition,
              let entries = extractedScript?.allEntries else {
            issues = []
            return
        }

        var allIssues = validationService.validateEntries(
            entries,
            definition: definition,
            tableProvider: { [definitionService] in try definitionService.loadTable($0) }
        )

        for (entryID, message) in syntaxIssues {
            allIssues.append(
                ValidationIssue(
                    entryID: entryID,
                    message: message,
                    severity: .error
                )
            )
        }

        issues = allIssues
    }

    private func initializeEntryNotes(from script: ExtractedScript, project: ScriptProject?) {
        var notesByID: [UUID: String] = [:]

        var recordByID: [UUID: ScriptEntryRecord] = [:]
        var recordByKey: [String: ScriptEntryRecord] = [:]
        if let project {
            for record in project.entries {
                if recordByID[record.id] == nil {
                    recordByID[record.id] = record
                }
                if recordByKey[record.key] == nil {
                    recordByKey[record.key] = record
                }
            }
        }

        for entry in script.allEntries {
            if let note = recordByID[entry.id]?.notes ?? recordByKey[entry.key]?.notes {
                notesByID[entry.id] = note
            } else if let note = project?.notes[entry.key] {
                notesByID[entry.id] = note
            } else {
                notesByID[entry.id] = entry.notes ?? ""
            }
        }

        entryNotesByID = notesByID
    }

    private func applyImportedEntries(_ imported: [ScriptEntryRecord]) throws -> ScriptImportResult {
        guard var script = extractedScript,
              let definition = currentDefinition else {
            throw NESTextError.validationFailure("No script is loaded")
        }

        var entryByID: [UUID: ScriptEntry] = [:]
        var entryByKey: [String: ScriptEntry] = [:]
        for entry in script.allEntries {
            if entryByID[entry.id] == nil {
                entryByID[entry.id] = entry
            }
            if entryByKey[entry.key] == nil {
                entryByKey[entry.key] = entry
            }
        }

        var matched = 0
        var unmatched = 0
        var parseErrors = 0

        for record in imported {
            guard let entry = entryByID[record.id] ?? entryByKey[record.key] else {
                unmatched += 1
                continue
            }

            guard let tableDef = definition.tableDefinition(id: entry.tableID) else {
                unmatched += 1
                continue
            }

            do {
                let table = try definitionService.loadTable(tableDef)
                let tokens = try EscapeTextSyntax.parse(record.editedText, table: table)
                var updated = entry
                updated.editedTokens = tokens
                script.replaceEntry(updated)
                entryNotesByID[entry.id] = record.notes
                syntaxIssues.removeValue(forKey: entry.id)
                matched += 1
            } catch {
                syntaxIssues[entry.id] = "\(record.key): \(error.localizedDescription)"
                parseErrors += 1
            }
        }

        extractedScript = script
        refreshValidation()
        if let definition = currentDefinition {
            project = makeProject(romURL: project?.romURL, definitionID: definition.id)
        }
        latestReinsertionReport = nil

        return ScriptImportResult(matched: matched, unmatched: unmatched, parseErrors: parseErrors)
    }

    private func makeProject(
        romURL: URL?,
        definitionID: String,
        browserState: BrowserQueryState? = nil
    ) -> ScriptProject {
        let sourceURL = romURL ?? URL(fileURLWithPath: "")
        let existingRecordsByID = Dictionary(uniqueKeysWithValues: (project?.entries ?? []).map { ($0.id, $0) })

        let records: [ScriptEntryRecord] = extractedScript?.allEntries.map { entry in
            let note = entryNotesByID[entry.id]
                ?? existingRecordsByID[entry.id]?.notes
                ?? entry.notes
                ?? ""

            return ScriptEntryRecord(
                id: entry.id,
                key: entry.key,
                editedText: EscapeTextSyntax.render(tokens: entry.editedTokens),
                notes: note
            )
        } ?? []

        let notesByKey = Dictionary(uniqueKeysWithValues: records.map { ($0.key, $0.notes) })

        return ScriptProject(
            romURL: sourceURL,
            gameDefinitionID: definitionID,
            entries: records,
            notes: notesByKey,
            browserState: browserState ?? project?.browserState
        )
    }
}

private struct ScriptImportResult {
    let matched: Int
    let unmatched: Int
    let parseErrors: Int

    var statusSuffix: String {
        var parts: [String] = []
        if unmatched > 0 {
            parts.append("\(unmatched) unmatched")
        }
        if parseErrors > 0 {
            parts.append("\(parseErrors) parse errors")
        }

        guard !parts.isEmpty else {
            return ""
        }
        return " (\(parts.joined(separator: ", ")))"
    }
}
