import Foundation
import NESTextCore

@MainActor
final class ProjectController: ObservableObject {
    @Published var project: ScriptProject?
    @Published var romInfo: ROMInfo?
    @Published var extractedScript: ExtractedScript?
    @Published var issues: [ValidationIssue] = []
    @Published var syntaxIssues: [UUID: String] = [:]
    @Published var statusMessage: String = "Open a .nes ROM to begin."
    @Published var selectedDefinitionTitle: String?

    private let romImportService: ROMImportServing
    private let definitionService: DefinitionServing
    private let extractionService: ExtractionServing
    private let validationService: ValidationServing
    private let reinsertionService: ReinsertionServing
    private let patchExportService: PatchExportServing

    private var currentROM: NESRom?
    private var originalROM: NESRom?
    private var currentDefinition: GameDefinition?
    private var bundledDefinitions: [GameDefinition] = []

    init(
        romImportService: ROMImportServing,
        definitionService: DefinitionServing,
        extractionService: ExtractionServing,
        validationService: ValidationServing,
        reinsertionService: ReinsertionServing,
        patchExportService: PatchExportServing
    ) {
        self.romImportService = romImportService
        self.definitionService = definitionService
        self.extractionService = extractionService
        self.validationService = validationService
        self.reinsertionService = reinsertionService
        self.patchExportService = patchExportService
    }

    static func live() -> ProjectController {
        ProjectController(
            romImportService: ROMImportService(),
            definitionService: GameDefinitionService(),
            extractionService: ExtractionOrchestrator(),
            validationService: ValidationOrchestrator(),
            reinsertionService: ReinsertionOrchestrator(),
            patchExportService: PatchExportOrchestrator()
        )
    }

    var groups: [ScriptGroup] {
        extractedScript?.groups ?? []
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
            refreshValidation()
            project = makeProject(romURL: project?.romURL, definitionID: definition.id)
        } catch {
            syntaxIssues[entryID] = error.localizedDescription
            refreshValidation()
        }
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

    func saveProject(to url: URL) {
        do {
            guard let currentDefinition else {
                throw NESTextError.validationFailure("No project is loaded")
            }
            let snapshot = makeProject(romURL: project?.romURL ?? url, definitionID: currentDefinition.id)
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
            refreshValidation()
            statusMessage = "Loaded project \(url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func applyProjectEdits(_ scriptProject: ScriptProject) {
        guard var script = extractedScript, let definition = currentDefinition else { return }

        let recordByKey = Dictionary(uniqueKeysWithValues: scriptProject.entries.map { ($0.key, $0) })

        for entry in script.allEntries {
            guard let record = recordByKey[entry.key],
                  let tableDef = definition.tableDefinition(id: entry.tableID) else {
                continue
            }

            do {
                let table = try definitionService.loadTable(tableDef)
                let tokens = try EscapeTextSyntax.parse(record.editedText, table: table)
                var updated = entry
                updated.editedTokens = tokens
                script.replaceEntry(updated)
            } catch {
                syntaxIssues[entry.id] = "\(record.key): \(error.localizedDescription)"
            }
        }

        extractedScript = script
    }

    private func buildModifiedROM() throws -> NESRom? {
        guard let currentROM,
              let definition = currentDefinition,
              let script = extractedScript else {
            return nil
        }

        refreshValidation()
        if issues.contains(where: { $0.severity == .error }) {
            return nil
        }

        let report = reinsertionService.reinsert(
            rom: currentROM,
            script: script,
            definition: definition,
            tableProvider: { [definitionService] in try definitionService.loadTable($0) }
        )

        if !report.errors.isEmpty {
            statusMessage = report.errors.joined(separator: "\n")
        }

        return report.outputRom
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

    private func makeProject(romURL: URL?, definitionID: String) -> ScriptProject {
        let sourceURL = romURL ?? URL(fileURLWithPath: "")
        let records: [ScriptEntryRecord] = extractedScript?.allEntries.map {
            ScriptEntryRecord(
                id: $0.id,
                key: $0.key,
                editedText: EscapeTextSyntax.render(tokens: $0.editedTokens),
                notes: ""
            )
        } ?? []

        return ScriptProject(
            romURL: sourceURL,
            gameDefinitionID: definitionID,
            entries: records,
            notes: [:]
        )
    }
}
