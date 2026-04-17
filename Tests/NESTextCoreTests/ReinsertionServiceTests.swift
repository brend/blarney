import XCTest
@testable import NESTextCore

final class ReinsertionServiceTests: XCTestCase {
    func testFixedLengthReinsertionSuccess() throws {
        let rom = try makeTestROM()
        let definition = makeTestDefinition()
        let table = makeASCIIStyleTable()

        let extractionService = ExtractionService()
        var script = try extractionService.extract(
            rom: rom,
            definition: definition,
            tableProvider: { _ in table }
        )

        var first = script.groups[0].entries[0]
        first.editedTokens = glyphTokens("HI")
        script.replaceEntry(first)

        let report = ReinsertionService().reinsert(
            rom: rom,
            script: script,
            definition: definition,
            tableProvider: { _ in table }
        )

        XCTAssertTrue(report.errors.isEmpty)
        XCTAssertNotNil(report.outputRom)

        let output = try XCTUnwrap(report.outputRom)
        XCTAssertEqual(output.prgRom[0x0100], 0x48) // H
        XCTAssertEqual(output.prgRom[0x0101], 0x49) // I
        XCTAssertEqual(output.prgRom[0x0102], 0xFF)
    }

    func testFixedLengthReinsertionRejectsOverflow() throws {
        let rom = try makeTestROM()
        let definition = makeTestDefinition()
        let table = makeASCIIStyleTable()

        let extractionService = ExtractionService()
        var script = try extractionService.extract(
            rom: rom,
            definition: definition,
            tableProvider: { _ in table }
        )

        var first = script.groups[0].entries[0]
        first.editedTokens = glyphTokens("HELLOTHERE")
        script.replaceEntry(first)

        let report = ReinsertionService().reinsert(
            rom: rom,
            script: script,
            definition: definition,
            tableProvider: { _ in table }
        )

        XCTAssertFalse(report.errors.isEmpty)
        XCTAssertNil(report.outputRom)
    }
}
