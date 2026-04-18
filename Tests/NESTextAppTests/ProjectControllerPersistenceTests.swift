import XCTest
import NESTextCore
import NESTextDefinitions
@testable import NESTextApp

@MainActor
final class ProjectControllerPersistenceTests: XCTestCase {
    func testSaveProjectPersistsPerEntryNotes() throws {
        let definition = makeDefinition()
        let script = makeScript()
        let table = TextTable(
            id: "main-table",
            mappings: [TableMapping(pattern: BytePattern(bytes: [0x41]), value: "A")],
            controlCodes: [],
            terminator: 0xFF
        )

        let controller = ProjectController(
            romImportService: StubROMImportService(rom: makeRom()),
            definitionService: StubDefinitionService(definition: definition, table: table),
            extractionService: StubExtractionService(script: script),
            validationService: StubValidationService(),
            reinsertionService: StubReinsertionService(),
            patchExportService: StubPatchExportService(),
            scriptTransferService: ScriptTransferService()
        )

        controller.openROM(url: URL(fileURLWithPath: "/tmp/rom.nes"))
        guard let entry = controller.extractedScript?.allEntries.first else {
            XCTFail("Entry should exist")
            return
        }

        controller.updateEntryNotes(entry.id, notes: "Translator note")

        let outputURL = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("project-\(UUID().uuidString).nestextproj")
        defer {
            try? FileManager.default.removeItem(at: outputURL)
        }

        controller.saveProject(to: outputURL)
        let data = try Data(contentsOf: outputURL)
        let saved = try JSONDecoder().decode(ScriptProject.self, from: data)

        XCTAssertEqual(saved.entries.first?.notes, "Translator note")
        XCTAssertEqual(saved.notes[entry.key], "Translator note")
    }

    private func makeRom() -> NESRom {
        let header = NESHeader(
            format: .iNES,
            mapper: 0,
            prgRomSize: 16_384,
            chrRomSize: 8_192,
            mirroring: .horizontal,
            hasTrainer: false
        )
        return NESRom(header: header, prgRom: Data(repeating: 0, count: 16_384), chrRom: Data(repeating: 0, count: 8_192))
    }

    private func makeDefinition() -> GameDefinition {
        GameDefinition(
            id: "test-definition",
            title: "Test",
            romFingerprint: nil,
            textTables: [TableDefinition(id: "main-table", type: "json", resource: "unused.json")],
            textRegions: [
                TextRegionDefinition(
                    id: "region",
                    name: "Region",
                    bank: nil,
                    offsetStart: 0,
                    offsetEnd: 32,
                    terminationMode: .terminated(byte: 0xFF),
                    pointerTableID: "ptr"
                )
            ],
            pointerTables: [
                PointerTableDefinition(
                    id: "ptr",
                    locationStart: 0,
                    locationEnd: 2,
                    pointerSize: 2,
                    baseAddress: 0x8000,
                    bankMode: .fixed(bank: 0),
                    entryCount: 1
                )
            ],
            extractionPlans: [ExtractionPlanDefinition(id: "plan", regionID: "region", tableID: "main-table", mode: "pointer-driven")],
            reinsertionPlans: [ReinsertionPlanDefinition(id: "reinsertion", regionID: "region", strategy: .fixedLength)],
            fontDefinition: nil
        )
    }

    private func makeScript() -> ExtractedScript {
        ExtractedScript(groups: [
            ScriptGroup(
                id: "group-1",
                name: "Group 1",
                entries: [
                    ScriptEntry(
                        id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
                        key: "line-1",
                        sourceBank: nil,
                        sourceOffset: 0,
                        sourceLength: 2,
                        originalBytes: [0x41, 0xFF],
                        originalTokens: [.glyph("A")],
                        editedTokens: [.glyph("A")],
                        notes: nil,
                        tableID: "main-table",
                        regionID: "region",
                        extractionPlanID: "plan",
                        terminationMode: .terminated(byte: 0xFF)
                    )
                ]
            )
        ])
    }
}

private struct StubROMImportService: ROMImportServing {
    let rom: NESRom

    func importROM(from url: URL) throws -> NESRom {
        rom
    }
}

private struct StubDefinitionService: DefinitionServing {
    let definition: GameDefinition
    let table: TextTable

    func loadBundledDefinitions() throws -> [GameDefinition] {
        [definition]
    }

    func matchDefinition(for rom: NESRom, candidates: [GameDefinition]) -> DefinitionService.MatchResult? {
        DefinitionService.MatchResult(definition: definition, isExactFingerprintMatch: true)
    }

    func loadTable(_ tableDefinition: TableDefinition) throws -> TextTable {
        table
    }

    func validate(_ definition: GameDefinition) throws {
    }
}

private struct StubExtractionService: ExtractionServing {
    let script: ExtractedScript

    func extract(rom: NESRom, definition: GameDefinition, tableProvider: (TableDefinition) throws -> TextTable) throws -> ExtractedScript {
        script
    }
}

private struct StubValidationService: ValidationServing {
    func validateEntries(_ entries: [ScriptEntry], definition: GameDefinition, tableProvider: (TableDefinition) throws -> TextTable) -> [ValidationIssue] {
        []
    }
}

private struct StubReinsertionService: ReinsertionServing {
    func reinsert(rom: NESRom, script: ExtractedScript, definition: GameDefinition, tableProvider: (TableDefinition) throws -> TextTable) -> ReinsertionReport {
        ReinsertionReport(changedEntries: [], warnings: [], errors: [], outputRom: rom)
    }
}

private struct StubPatchExportService: PatchExportServing {
    func exportIPS(original: NESRom, modified: NESRom) throws -> Data {
        Data()
    }
}
