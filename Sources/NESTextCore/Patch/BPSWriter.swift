import Foundation

public enum BPSWriter {
    public static func makePatch(original: Data, modified: Data) throws -> Data {
        throw NESTextError.unsupportedFeature("BPS export is not implemented in Milestone 1")
    }
}
