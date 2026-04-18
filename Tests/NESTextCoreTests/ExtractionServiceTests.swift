import XCTest
@testable import NESTextCore

final class ExtractionServiceTests: XCTestCase {
    func testPointerDrivenExtraction() throws {
        let rom = try makeTestROM()
        let definition = makeTestDefinition()
        let table = makeASCIIStyleTable()

        let service = ExtractionService()
        let script = try service.extract(
            rom: rom,
            definition: definition,
            tableProvider: { _ in table }
        )

        XCTAssertEqual(script.groups.count, 1)
        XCTAssertEqual(script.groups[0].entries.count, 4)
        XCTAssertEqual(script.groups[0].entries[0].sourceOffset, 0x0100)

        let rendered = EscapeTextSyntax.render(tokens: script.groups[0].entries[0].originalTokens)
        XCTAssertEqual(rendered, "HELLO")
    }

    func testBitmaskTerminatedExtraction() throws {
        let rom = try makeBitmaskTestROM()
        let definition = makeBitmaskTestDefinition()
        let table = TextTable(
            id: "bitmask-table",
            mappings: [
                TableMapping(pattern: BytePattern(bytes: [0x41]), value: "A"),
                TableMapping(pattern: BytePattern(bytes: [0x42]), value: "B")
            ],
            controlCodes: [
                ControlCodeDefinition(name: "END_TEST", bytes: [0xC3], parameterLength: 0)
            ],
            terminator: 0xFF
        )

        let service = ExtractionService()
        let script = try service.extract(
            rom: rom,
            definition: definition,
            tableProvider: { _ in table }
        )

        XCTAssertEqual(script.groups.count, 1)
        XCTAssertEqual(script.groups[0].entries.count, 1)
        XCTAssertEqual(script.groups[0].entries[0].sourceLength, 3)

        let rendered = EscapeTextSyntax.render(tokens: script.groups[0].entries[0].originalTokens)
        XCTAssertEqual(rendered, "AB[END_TEST]")
    }

    private func makeBitmaskTestDefinition() -> GameDefinition {
        GameDefinition(
            id: "bitmask.definition",
            title: "Bitmask Test",
            romFingerprint: ROMFingerprint(prgCrc32: nil, fullSha256: nil, expectedMapper: 0, expectedPRGSize: 16384),
            textTables: [
                TableDefinition(id: "main", type: "json", resource: "unused.json")
            ],
            textRegions: [
                TextRegionDefinition(
                    id: "dialogue",
                    name: "Dialogue",
                    bank: 0,
                    offsetStart: 0x0100,
                    offsetEnd: 0x0200,
                    terminationMode: .bitmaskTerminated(mask: 0xC0, value: 0xC0),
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
            extractionPlans: [
                ExtractionPlanDefinition(id: "main", regionID: "dialogue", tableID: "main", mode: "pointer-driven")
            ],
            reinsertionPlans: [
                ReinsertionPlanDefinition(id: "main-write", regionID: "dialogue", strategy: .fixedLength)
            ],
            fontDefinition: nil
        )
    }

    private func makeBitmaskTestROM() throws -> NESRom {
        var data = Data([0x4E, 0x45, 0x53, 0x1A, 0x01, 0x00, 0x00, 0x00])
        data.append(Data(repeating: 0, count: 8))

        var prg = Data(repeating: 0, count: 0x4000)
        prg[0] = 0x00
        prg[1] = 0x81
        prg[0x0100] = 0x41
        prg[0x0101] = 0x42
        prg[0x0102] = 0xC3

        data.append(prg)
        return try ROMLoader.load(data: data)
    }
}
