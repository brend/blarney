import Foundation

public enum ROMLoader {
    public static func load(data: Data) throws -> NESRom {
        let header = try NESHeaderParser.parse(from: data)
        let trainerSize = header.hasTrainer ? 512 : 0
        let prgStart = 16 + trainerSize
        let prgEnd = prgStart + header.prgRomSize
        let chrEnd = prgEnd + header.chrRomSize

        guard data.count >= chrEnd else {
            throw NESTextError.romTooSmall(expected: chrEnd, actual: data.count)
        }

        let prgRom = data.subdata(in: prgStart..<prgEnd)
        let chrRom = data.subdata(in: prgEnd..<chrEnd)

        return NESRom(header: header, prgRom: prgRom, chrRom: chrRom)
    }

    public static func load(url: URL) throws -> NESRom {
        let data = try Data(contentsOf: url)
        return try load(data: data)
    }
}
