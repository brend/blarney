import XCTest
@testable import NESTextCore

final class DefaultTextCodecTests: XCTestCase {
    func testDecodeEncodeRoundTrip() throws {
        let table = makeASCIIStyleTable()
        let codec = DefaultTextCodec(table: table)

        let bytes: [UInt8] = [0x48, 0x45, 0x4C, 0x4C, 0x4F, 0xFE, 0x57, 0x4F, 0x52, 0x4C, 0x44]
        let tokens = try codec.decode(bytes)
        let encoded = try codec.encode(tokens)

        XCTAssertEqual(encoded, bytes)
        XCTAssertEqual(tokens.count, 11)
    }

    func testUnknownGlyphFailsEncode() throws {
        let table = makeASCIIStyleTable()
        let codec = DefaultTextCodec(table: table)

        XCTAssertThrowsError(try codec.encode([.glyph("*")]))
    }
}
