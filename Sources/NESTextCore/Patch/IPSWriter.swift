import Foundation

public enum IPSWriter {
    public static func makePatch(original: Data, modified: Data) throws -> Data {
        guard original.count == modified.count else {
            throw NESTextError.unsupportedFeature("IPS export currently requires equal-sized files")
        }

        var patch = Data("PATCH".utf8)
        var index = 0

        while index < original.count {
            if original[index] == modified[index] {
                index += 1
                continue
            }

            let start = index
            var changed: [UInt8] = []

            while index < original.count,
                  original[index] != modified[index],
                  changed.count < 0xFFFF {
                changed.append(modified[index])
                index += 1
            }

            guard start <= 0xFF_FFFF else {
                throw NESTextError.unsupportedFeature("IPS offset exceeds 24-bit limit")
            }

            let offsetBytes: [UInt8] = [
                UInt8((start >> 16) & 0xFF),
                UInt8((start >> 8) & 0xFF),
                UInt8(start & 0xFF)
            ]
            patch.append(contentsOf: offsetBytes)

            let size = UInt16(changed.count)
            patch.append(UInt8((size >> 8) & 0xFF))
            patch.append(UInt8(size & 0xFF))
            patch.append(contentsOf: changed)
        }

        patch.append(Data("EOF".utf8))
        return patch
    }
}
