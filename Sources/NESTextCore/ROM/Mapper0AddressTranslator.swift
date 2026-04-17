import Foundation

public struct Mapper0AddressTranslator: AddressTranslator {
    public init() {}

    public func fileOffset(forPRGAddress address: PRGAddress, rom: NESRom) throws -> Int {
        let bankSize = 0x4000
        let localAddress = Int(address.address) - 0x8000

        guard address.bank >= 0, address.bank < rom.prgBankCount16K else {
            throw NESTextError.invalidAddress(bank: address.bank, address: address.address)
        }

        guard localAddress >= 0, localAddress < bankSize else {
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
