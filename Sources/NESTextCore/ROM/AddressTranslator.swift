import Foundation

public struct PRGAddress: Equatable, Codable {
    public let bank: Int
    public let address: UInt16

    public init(bank: Int, address: UInt16) {
        self.bank = bank
        self.address = address
    }
}

public protocol AddressTranslator {
    func fileOffset(forPRGAddress address: PRGAddress, rom: NESRom) throws -> Int
    func prgAddress(forFileOffset offset: Int, rom: NESRom) throws -> PRGAddress
}

public enum AddressTranslatorFactory {
    public static func make(for mapper: Int) throws -> AddressTranslator {
        switch mapper {
        case 0:
            return Mapper0AddressTranslator()
        case 1:
            return Mapper1AddressTranslator()
        default:
            throw NESTextError.unsupportedMapper(mapper)
        }
    }
}
