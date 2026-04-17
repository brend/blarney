import Foundation

public struct NESRom: Equatable {
    public let header: NESHeader
    public var prgRom: Data
    public var chrRom: Data

    public init(header: NESHeader, prgRom: Data, chrRom: Data) {
        self.header = header
        self.prgRom = prgRom
        self.chrRom = chrRom
    }

    public var prgBankCount16K: Int {
        prgRom.count / 0x4000
    }

    public var rawFileData: Data {
        var data = Data([0x4E, 0x45, 0x53, 0x1A])
        data.append(UInt8(header.prgRomSize / 0x4000))
        data.append(UInt8(header.chrRomSize / 0x2000))

        var flags6: UInt8 = 0
        switch header.mirroring {
        case .horizontal:
            flags6 = 0
        case .vertical:
            flags6 = 0x01
        case .fourScreen:
            flags6 = 0x08
        }
        if header.hasTrainer {
            flags6 |= 0x04
        }
        flags6 |= UInt8((header.mapper & 0x0F) << 4)

        let mapperUpper = UInt8(header.mapper & 0xF0)
        data.append(flags6)
        data.append(mapperUpper)

        data.append(Data(repeating: 0, count: 8))

        if header.hasTrainer {
            data.append(Data(repeating: 0, count: 512))
        }

        data.append(prgRom)
        data.append(chrRom)
        return data
    }
}
