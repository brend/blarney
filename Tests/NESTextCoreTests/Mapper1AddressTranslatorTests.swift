import XCTest
@testable import NESTextCore

final class Mapper1AddressTranslatorTests: XCTestCase {
    func testMapper1ResolvesLowerWindowAddress() throws {
        let rom = makeMapper1ROM(prgBanks16K: 8)
        let translator = Mapper1AddressTranslator()

        let offset = try translator.fileOffset(
            forPRGAddress: PRGAddress(bank: 1, address: 0x8000),
            rom: rom
        )

        XCTAssertEqual(offset, 0x4000)
    }

    func testMapper1ResolvesUpperWindowAddress() throws {
        let rom = makeMapper1ROM(prgBanks16K: 8)
        let translator = Mapper1AddressTranslator()

        let offset = try translator.fileOffset(
            forPRGAddress: PRGAddress(bank: 3, address: 0xC010),
            rom: rom
        )

        XCTAssertEqual(offset, (3 * 0x4000) + 0x10)
    }

    func testMapper1RejectsInvalidCPUAddress() throws {
        let rom = makeMapper1ROM(prgBanks16K: 8)
        let translator = Mapper1AddressTranslator()

        XCTAssertThrowsError(
            try translator.fileOffset(
                forPRGAddress: PRGAddress(bank: 0, address: 0x7FFF),
                rom: rom
            )
        )
    }

    func testFactorySupportsMapper1() throws {
        let translator = try AddressTranslatorFactory.make(for: 1)
        XCTAssertTrue(translator is Mapper1AddressTranslator)
    }

    private func makeMapper1ROM(prgBanks16K: Int) -> NESRom {
        let header = NESHeader(
            format: .iNES,
            mapper: 1,
            prgRomSize: prgBanks16K * 0x4000,
            chrRomSize: 0,
            mirroring: .horizontal,
            hasTrainer: false
        )

        return NESRom(
            header: header,
            prgRom: Data(repeating: 0, count: prgBanks16K * 0x4000),
            chrRom: Data()
        )
    }
}
