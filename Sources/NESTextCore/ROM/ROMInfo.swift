import Foundation

public struct ROMInfo: Equatable {
    public let mapper: Int
    public let prgSize: Int
    public let chrSize: Int
    public let format: NESFormat
    public let prgCRC32: UInt32

    public init(mapper: Int, prgSize: Int, chrSize: Int, format: NESFormat, prgCRC32: UInt32) {
        self.mapper = mapper
        self.prgSize = prgSize
        self.chrSize = chrSize
        self.format = format
        self.prgCRC32 = prgCRC32
    }
}

public extension NESRom {
    var info: ROMInfo {
        ROMInfo(
            mapper: header.mapper,
            prgSize: header.prgRomSize,
            chrSize: header.chrRomSize,
            format: header.format,
            prgCRC32: CRC32.compute(prgRom)
        )
    }
}
