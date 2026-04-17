import CryptoKit
import Foundation

public struct ROMFingerprintInfo: Equatable {
    public let prgCRC32: UInt32
    public let fullSHA256: String
    public let mapper: Int
    public let prgSize: Int

    public init(prgCRC32: UInt32, fullSHA256: String, mapper: Int, prgSize: Int) {
        self.prgCRC32 = prgCRC32
        self.fullSHA256 = fullSHA256
        self.mapper = mapper
        self.prgSize = prgSize
    }
}

public enum ROMFingerprinting {
    public static func fingerprint(rom: NESRom) -> ROMFingerprintInfo {
        let fileData = rom.rawFileData
        let digest = SHA256.hash(data: fileData)
        let hash = digest.map { String(format: "%02x", $0) }.joined()
        let crc = CRC32.compute(rom.prgRom)
        return ROMFingerprintInfo(
            prgCRC32: crc,
            fullSHA256: hash,
            mapper: rom.header.mapper,
            prgSize: rom.header.prgRomSize
        )
    }
}

public enum CRC32 {
    private static let table: [UInt32] = {
        (0..<256).map { index in
            var c = UInt32(index)
            for _ in 0..<8 {
                if c & 1 != 0 {
                    c = 0xEDB88320 ^ (c >> 1)
                } else {
                    c >>= 1
                }
            }
            return c
        }
    }()

    public static func compute(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            let idx = Int((crc ^ UInt32(byte)) & 0xFF)
            crc = table[idx] ^ (crc >> 8)
        }
        return crc ^ 0xFFFF_FFFF
    }
}
