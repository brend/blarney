import Foundation

public struct PointerTable: Codable, Equatable {
    public let id: String
    public let location: Range<Int>
    public let pointerSize: Int
    public let baseAddress: UInt16
    public let bankMode: PointerBankMode
    public let entryCount: Int

    public init(
        id: String,
        location: Range<Int>,
        pointerSize: Int,
        baseAddress: UInt16,
        bankMode: PointerBankMode,
        entryCount: Int
    ) {
        self.id = id
        self.location = location
        self.pointerSize = pointerSize
        self.baseAddress = baseAddress
        self.bankMode = bankMode
        self.entryCount = entryCount
    }
}
