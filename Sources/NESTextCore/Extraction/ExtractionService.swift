import Foundation

public final class ExtractionService {
    public init() {}

    public func extract(
        rom: NESRom,
        definition: GameDefinition,
        tableProvider: (TableDefinition) throws -> TextTable
    ) throws -> ExtractedScript {
        let translator = try AddressTranslatorFactory.make(for: rom.header.mapper)
        var groups: [ScriptGroup] = []

        for plan in definition.extractionPlans {
            guard plan.mode == "pointer-driven" else {
                throw NESTextError.unsupportedFeature("Only pointer-driven extraction is supported in v1")
            }

            guard let regionDef = definition.regionDefinition(id: plan.regionID) else {
                throw NESTextError.missingDefinition("Missing region for plan \(plan.id)")
            }
            guard let pointerID = regionDef.pointerTableID,
                  let pointerDef = definition.pointerTableDefinition(id: pointerID) else {
                throw NESTextError.missingDefinition("Region \(regionDef.id) requires a pointer table")
            }
            guard let tableDef = definition.tableDefinition(id: plan.tableID) else {
                throw NESTextError.missingDefinition("Missing table for plan \(plan.id)")
            }

            let table = try tableProvider(tableDef)
            let codec = DefaultTextCodec(table: table)
            let entries = try extractEntries(
                rom: rom,
                region: regionDef,
                pointerTable: pointerDef,
                plan: plan,
                codec: codec,
                translator: translator
            )

            groups.append(ScriptGroup(id: plan.id, name: regionDef.name, entries: entries))
        }

        return ExtractedScript(groups: groups)
    }

    private func extractEntries(
        rom: NESRom,
        region: TextRegionDefinition,
        pointerTable: PointerTableDefinition,
        plan: ExtractionPlanDefinition,
        codec: DefaultTextCodec,
        translator: AddressTranslator
    ) throws -> [ScriptEntry] {
        guard pointerTable.pointerSize == 2 else {
            throw NESTextError.unsupportedFeature("v1 supports only 16-bit pointer tables")
        }

        let availableEntries = pointerTable.location.count / pointerTable.pointerSize
        let entryCount = min(pointerTable.entryCount, availableEntries)
        var results: [ScriptEntry] = []

        for index in 0..<entryCount {
            let pointerOffset = pointerTable.locationStart + (index * pointerTable.pointerSize)
            let pointerValue = try readWordLE(from: rom.prgRom, at: pointerOffset)

            let bank = try resolveBank(pointerTable.bankMode, regionBank: region.bank, index: index)
            let targetOffset = try translator.fileOffset(
                forPRGAddress: PRGAddress(bank: bank, address: pointerValue),
                rom: rom
            )

            guard region.offsetRange.contains(targetOffset) else {
                throw NESTextError.decodeFailure(
                    "Pointer \(index) resolved to offset \(targetOffset), outside region \(region.offsetStart)-\(region.offsetEnd)"
                )
            }

            let extraction = try extractString(
                from: rom.prgRom,
                startOffset: targetOffset,
                region: region
            )

            let decoded = try codec.decode(extraction.decodedPayload)
            let entry = ScriptEntry(
                id: UUID(),
                key: "\(plan.id).\(index)",
                sourceBank: bank,
                sourceOffset: targetOffset,
                sourceLength: extraction.sourceLength,
                originalBytes: extraction.slotBytes,
                originalTokens: decoded,
                editedTokens: decoded,
                notes: nil,
                tableID: plan.tableID,
                regionID: region.id,
                extractionPlanID: plan.id,
                terminationMode: region.terminationMode
            )
            results.append(entry)
        }

        return results
    }

    private func extractString(
        from prg: Data,
        startOffset: Int,
        region: TextRegionDefinition
    ) throws -> (decodedPayload: [UInt8], slotBytes: [UInt8], sourceLength: Int) {
        switch region.terminationMode {
        case .fixedLength(let length):
            let end = startOffset + length
            guard end <= prg.count else {
                throw NESTextError.outOfBounds(offset: end)
            }
            let bytes = Array(prg[startOffset..<end])
            return (decodedPayload: bytes, slotBytes: bytes, sourceLength: length)

        case .terminated(let terminator):
            var cursor = startOffset
            var payload: [UInt8] = []
            var slotBytes: [UInt8] = []
            while cursor < region.offsetEnd && cursor < prg.count {
                let byte = prg[cursor]
                slotBytes.append(byte)
                cursor += 1
                if byte == terminator {
                    return (decodedPayload: payload, slotBytes: slotBytes, sourceLength: slotBytes.count)
                }
                payload.append(byte)
            }
            throw NESTextError.decodeFailure("String at offset \(startOffset) missing terminator before region end")

        case .bitmaskTerminated(let mask, let value):
            var cursor = startOffset
            var payload: [UInt8] = []
            while cursor < region.offsetEnd && cursor < prg.count {
                let byte = prg[cursor]
                payload.append(byte)
                cursor += 1
                if (byte & mask) == value {
                    return (decodedPayload: payload, slotBytes: payload, sourceLength: payload.count)
                }
            }
            throw NESTextError.decodeFailure("String at offset \(startOffset) missing bitmask terminator before region end")

        case .custom:
            throw NESTextError.unsupportedFeature("Custom termination is unsupported in v1")
        }
    }

    private func resolveBank(_ mode: PointerBankMode, regionBank: Int?, index: Int) throws -> Int {
        switch mode {
        case .fixed(let bank):
            return bank
        case .sameAsRegion:
            guard let regionBank else {
                throw NESTextError.invalidDefinition("Pointer bank mode sameAsRegion requires region bank")
            }
            return regionBank
        case .explicit(let banks):
            guard index < banks.count else {
                throw NESTextError.invalidDefinition("Explicit bank list missing index \(index)")
            }
            return banks[index]
        }
    }

    private func readWordLE(from data: Data, at offset: Int) throws -> UInt16 {
        guard offset >= 0, offset + 1 < data.count else {
            throw NESTextError.outOfBounds(offset: offset)
        }
        return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }
}
