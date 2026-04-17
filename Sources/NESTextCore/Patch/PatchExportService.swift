import Foundation

public final class PatchExportService {
    public init() {}

    public func exportIPS(original: NESRom, modified: NESRom) throws -> Data {
        try IPSWriter.makePatch(original: original.rawFileData, modified: modified.rawFileData)
    }
}
