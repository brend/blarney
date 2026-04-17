import Foundation

public enum ReinsertionStrategy: String, Codable, Equatable {
    case fixedLength
    case repackRegion
    case repointToFreeSpace
}
