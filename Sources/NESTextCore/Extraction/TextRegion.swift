import Foundation

public struct TextRegion: Codable, Equatable {
    public let id: String
    public let name: String
    public let bank: Int?
    public let offsetRange: Range<Int>
    public let terminationMode: TerminationMode
    public let pointerTableID: String?

    public init(
        id: String,
        name: String,
        bank: Int?,
        offsetRange: Range<Int>,
        terminationMode: TerminationMode,
        pointerTableID: String?
    ) {
        self.id = id
        self.name = name
        self.bank = bank
        self.offsetRange = offsetRange
        self.terminationMode = terminationMode
        self.pointerTableID = pointerTableID
    }
}
