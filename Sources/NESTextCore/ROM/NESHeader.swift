import Foundation

public enum NESFormat: String, Codable {
    case iNES
    case nes2
}

public enum Mirroring: String, Codable {
    case horizontal
    case vertical
    case fourScreen
}

public struct NESHeader: Equatable, Codable {
    public let format: NESFormat
    public let mapper: Int
    public let prgRomSize: Int
    public let chrRomSize: Int
    public let mirroring: Mirroring
    public let hasTrainer: Bool

    public init(
        format: NESFormat,
        mapper: Int,
        prgRomSize: Int,
        chrRomSize: Int,
        mirroring: Mirroring,
        hasTrainer: Bool
    ) {
        self.format = format
        self.mapper = mapper
        self.prgRomSize = prgRomSize
        self.chrRomSize = chrRomSize
        self.mirroring = mirroring
        self.hasTrainer = hasTrainer
    }
}
