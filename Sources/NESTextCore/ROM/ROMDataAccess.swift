import Foundation

public extension NESRom {
    func readByte(atPRGOffset offset: Int) throws -> UInt8 {
        guard offset >= 0, offset < prgRom.count else {
            throw NESTextError.outOfBounds(offset: offset)
        }
        return prgRom[offset]
    }

    func readWordLE(atPRGOffset offset: Int) throws -> UInt16 {
        let lo = try readByte(atPRGOffset: offset)
        let hi = try readByte(atPRGOffset: offset + 1)
        return UInt16(lo) | (UInt16(hi) << 8)
    }

    mutating func write(bytes: [UInt8], atPRGOffset offset: Int) throws {
        guard offset >= 0 else {
            throw NESTextError.outOfBounds(offset: offset)
        }
        guard offset + bytes.count <= prgRom.count else {
            throw NESTextError.outOfBounds(offset: offset + bytes.count)
        }
        prgRom.replaceSubrange(offset..<(offset + bytes.count), with: bytes)
    }
}
