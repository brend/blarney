import Foundation

public enum TextToken: Equatable, Codable {
    case glyph(String)
    case control(ControlCode)
}

public struct ControlCode: Equatable, Codable {
    public let name: String
    public let bytes: [UInt8]
    public let parameters: [UInt8]

    public init(name: String, bytes: [UInt8], parameters: [UInt8]) {
        self.name = name
        self.bytes = bytes
        self.parameters = parameters
    }
}
