import Foundation

/// Mapper 1 translator that treats the provided bank as a logical 16KB PRG bank index.
/// This keeps address resolution definition-driven instead of emulating runtime bank writes.
public struct Mapper1AddressTranslator: AddressTranslator {
    public init() {}

    public func fileOffset(forPRGAddress address: PRGAddress, rom: NESRom) throws -> Int {
        let bankSize = 0x4000

        guard address.bank >= 0, address.bank < rom.prgBankCount16K else {
            throw NESTextError.invalidAddress(bank: address.bank, address: address.address)
        }

        let localAddress: Int
        switch Int(address.address) {
        case 0x8000...0xBFFF:
            localAddress = Int(address.address) - 0x8000
        case 0xC000...0xFFFF:
            localAddress = Int(address.address) - 0xC000
        default:
            throw NESTextError.invalidAddress(bank: address.bank, address: address.address)
        }

        let offset = (address.bank * bankSize) + localAddress
        guard offset < rom.prgRom.count else {
            throw NESTextError.outOfBounds(offset: offset)
        }

        return offset
    }

    public func prgAddress(forFileOffset offset: Int, rom: NESRom) throws -> PRGAddress {
        guard offset >= 0, offset < rom.prgRom.count else {
            throw NESTextError.outOfBounds(offset: offset)
        }

        let bankSize = 0x4000
        let bank = offset / bankSize
        let local = offset % bankSize
        let address = UInt16(local + 0x8000)
        return PRGAddress(bank: bank, address: address)
    }
}
