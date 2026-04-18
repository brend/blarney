import XCTest
import NESTextCore
@testable import NESTextApp

final class ScriptTransferServiceTests: XCTestCase {
    func testCSVExportRoundTripPreservesEscapedFields() throws {
        let service = ScriptTransferService()
        let entries = [
            ScriptEntryRecord(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                key: "entry-1",
                editedText: "Line 1\nLine, 2 \"quoted\"",
                notes: "Needs review"
            )
        ]

        let data = try service.exportEntries(entries, as: .csv)
        let imported = try service.importEntries(from: data, format: .csv)

        XCTAssertEqual(imported.count, 1)
        XCTAssertEqual(imported[0], entries[0])
    }

    func testJSONImportSupportsPayloadObjectAndArray() throws {
        let service = ScriptTransferService()
        let entry = ScriptEntryRecord(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            key: "entry-2",
            editedText: "HELLO",
            notes: "note"
        )

        let payloadJSON = """
        {"entries":[{"id":"\(entry.id.uuidString)","key":"entry-2","editedText":"HELLO","notes":"note"}]}
        """.data(using: .utf8)!

        let arrayJSON = """
        [{"id":"\(entry.id.uuidString)","key":"entry-2","editedText":"HELLO","notes":"note"}]
        """.data(using: .utf8)!

        XCTAssertEqual(try service.importEntries(from: payloadJSON, format: .json), [entry])
        XCTAssertEqual(try service.importEntries(from: arrayJSON, format: .json), [entry])
    }

    func testMalformedCSVThrowsValidationError() {
        let service = ScriptTransferService()
        let badCSV = Data("id,key,editedText,notes\n\"unterminated".utf8)

        XCTAssertThrowsError(try service.importEntries(from: badCSV, format: .csv)) { error in
            XCTAssertEqual(error as? NESTextError, .validationFailure("Malformed CSV: unclosed quoted field"))
        }
    }
}
