import Foundation

public protocol TextCodec {
    func decode(_ bytes: [UInt8]) throws -> [TextToken]
    func encode(_ tokens: [TextToken]) throws -> [UInt8]
}
