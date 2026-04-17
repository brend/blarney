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
}
