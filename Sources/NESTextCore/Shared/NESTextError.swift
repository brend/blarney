import Foundation

public enum NESTextError: LocalizedError, Equatable {
    case invalidNESHeader
    case unsupportedMapper(Int)
    case romTooSmall(expected: Int, actual: Int)
    case outOfBounds(offset: Int)
    case invalidAddress(bank: Int, address: UInt16)
    case unsupportedFeature(String)
    case missingDefinition(String)
    case invalidDefinition(String)
    case decodeFailure(String)
    case encodeFailure(String)
    case validationFailure(String)
    case reinsertionFailure(String)

    public var errorDescription: String? {
        switch self {
        case .invalidNESHeader:
            return "Invalid NES header"
        case .unsupportedMapper(let mapper):
            return "Unsupported mapper: \(mapper)"
        case .romTooSmall(let expected, let actual):
            return "ROM too small. Expected at least \(expected) bytes, got \(actual)."
        case .outOfBounds(let offset):
            return "Offset out of bounds: \(offset)"
        case .invalidAddress(let bank, let address):
            return String(format: "Invalid PRG address bank=%d address=%04X", bank, address)
        case .unsupportedFeature(let message):
            return message
        case .missingDefinition(let message):
            return message
        case .invalidDefinition(let message):
            return message
        case .decodeFailure(let message):
            return message
        case .encodeFailure(let message):
            return message
        case .validationFailure(let message):
            return message
        case .reinsertionFailure(let message):
            return message
        }
    }
}
