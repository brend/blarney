import Foundation

public enum NESHeaderParser {
    public static func parse(from data: Data) throws -> NESHeader {
        guard data.count >= 16 else {
            throw NESTextError.invalidNESHeader
        }

        guard data[0] == 0x4E, data[1] == 0x45, data[2] == 0x53, data[3] == 0x1A else {
            throw NESTextError.invalidNESHeader
        }

        let prgBanks = Int(data[4])
        let chrBanks = Int(data[5])
        let flags6 = data[6]
        let flags7 = data[7]

        let format: NESFormat = (flags7 & 0x0C) == 0x08 ? .nes2 : .iNES
        let mapper = Int((flags6 >> 4) | (flags7 & 0xF0))

        let hasTrainer = (flags6 & 0x04) != 0

        let mirroring: Mirroring
        if (flags6 & 0x08) != 0 {
            mirroring = .fourScreen
        } else if (flags6 & 0x01) != 0 {
            mirroring = .vertical
        } else {
            mirroring = .horizontal
        }

        // For v1, treat NES 2.0 extended size fields as unsupported and use base fields.
        let prgRomSize = prgBanks * 0x4000
        let chrRomSize = chrBanks * 0x2000

        return NESHeader(
            format: format,
            mapper: mapper,
            prgRomSize: prgRomSize,
            chrRomSize: chrRomSize,
            mirroring: mirroring,
            hasTrainer: hasTrainer
        )
    }
}
