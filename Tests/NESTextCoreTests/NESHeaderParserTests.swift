import XCTest
@testable import NESTextCore

final class NESHeaderParserTests: XCTestCase {
    func testParsesINesHeader() throws {
        var data = Data([0x4E, 0x45, 0x53, 0x1A, 0x02, 0x01, 0x10, 0x00])
        data.append(Data(repeating: 0, count: 8))

        let header = try NESHeaderParser.parse(from: data)

        XCTAssertEqual(header.format, .iNES)
        XCTAssertEqual(header.mapper, 1)
        XCTAssertEqual(header.prgRomSize, 0x8000)
        XCTAssertEqual(header.chrRomSize, 0x2000)
        XCTAssertEqual(header.mirroring, .horizontal)
        XCTAssertFalse(header.hasTrainer)
    }

    func testRejectsInvalidMagic() {
        let data = Data(repeating: 0, count: 16)
        XCTAssertThrowsError(try NESHeaderParser.parse(from: data))
    }
}
