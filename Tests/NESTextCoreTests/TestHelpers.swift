import Foundation
@testable import NESTextCore

func makeASCIIStyleTable() -> TextTable {
    let mappings = ([" ", "!", ".", "?", ",", "-", ":"] +
                    (0...9).map(String.init) +
                    (65...90).map { String(UnicodeScalar($0)!) })
        .enumerated()
        .map { index, glyph -> TableMapping in
            let code: UInt8
            switch glyph {
            case " ": code = 0x20
            case "!": code = 0x21
            case ".": code = 0x2E
            case "?": code = 0x3F
            case ",": code = 0x2C
            case "-": code = 0x2D
            case ":": code = 0x3A
            default:
                if let scalar = glyph.unicodeScalars.first {
                    code = UInt8(scalar.value)
                } else {
                    code = UInt8(index)
                }
            }
            return TableMapping(pattern: BytePattern(bytes: [code]), value: glyph)
        }

    return TextTable(
        id: "test-table",
        mappings: mappings,
        controlCodes: [ControlCodeDefinition(name: "BR", bytes: [0xFE], parameterLength: 0)],
        terminator: 0xFF
    )
}

func makeTestDefinition() -> GameDefinition {
    GameDefinition(
        id: "test.definition",
        title: "Test",
        romFingerprint: ROMFingerprint(prgCrc32: nil, fullSha256: nil, expectedMapper: 0, expectedPRGSize: 16384),
        textTables: [
            TableDefinition(id: "main", type: "json", resource: "unused.json")
        ],
        textRegions: [
            TextRegionDefinition(
                id: "dialogue",
                name: "Dialogue",
                bank: 0,
                offsetStart: 0x0100,
                offsetEnd: 0x0800,
                terminationMode: .terminated(byte: 0xFF),
                pointerTableID: "ptr"
            )
        ],
        pointerTables: [
            PointerTableDefinition(
                id: "ptr",
                locationStart: 0,
                locationEnd: 8,
                pointerSize: 2,
                baseAddress: 0x8000,
                bankMode: .fixed(bank: 0),
                entryCount: 4
            )
        ],
        extractionPlans: [
            ExtractionPlanDefinition(id: "main", regionID: "dialogue", tableID: "main", mode: "pointer-driven")
        ],
        reinsertionPlans: [
            ReinsertionPlanDefinition(id: "main-write", regionID: "dialogue", strategy: .fixedLength)
        ],
        fontDefinition: nil
    )
}

func makeTestROM() throws -> NESRom {
    var data = Data([0x4E, 0x45, 0x53, 0x1A, 0x01, 0x00, 0x00, 0x00])
    data.append(Data(repeating: 0, count: 8))

    var prg = Data(repeating: 0, count: 0x4000)

    // Four little-endian pointers in CPU space (bank 0, base 0x8000).
    let pointerAddresses: [UInt16] = [0x8100, 0x8110, 0x8120, 0x8130]
    for (index, ptr) in pointerAddresses.enumerated() {
        let offset = index * 2
        prg[offset] = UInt8(ptr & 0xFF)
        prg[offset + 1] = UInt8((ptr >> 8) & 0xFF)
    }

    let strings = ["HELLO", "WORLD", "NES", "TEXT"]
    let starts = [0x0100, 0x0110, 0x0120, 0x0130]
    for (string, start) in zip(strings, starts) {
        let bytes = Array(string.utf8)
        for (index, byte) in bytes.enumerated() {
            prg[start + index] = byte
        }
        prg[start + bytes.count] = 0xFF
    }

    data.append(prg)
    return try ROMLoader.load(data: data)
}

func glyphTokens(_ text: String) -> [TextToken] {
    text.map { .glyph(String($0)) }
}
