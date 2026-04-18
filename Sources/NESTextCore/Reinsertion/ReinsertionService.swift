import Foundation

public final class ReinsertionService {
    public init() {}

    public func reinsert(
        rom: NESRom,
        script: ExtractedScript,
        definition: GameDefinition,
        tableProvider: (TableDefinition) throws -> TextTable
    ) -> ReinsertionReport {
        var changedEntries: [String] = []
        var warnings: [String] = []
        var errors: [String] = []
        var occupiedRanges: [Range<Int>] = []
        var outputRom = rom

        for entry in script.allEntries {
            if entry.editedTokens == entry.originalTokens {
                continue
            }

            guard let reinsertionPlan = definition.reinsertionPlan(forRegionID: entry.regionID) else {
                errors.append("Missing reinsertion plan for region \(entry.regionID)")
                continue
            }

            guard reinsertionPlan.strategy == .fixedLength else {
                errors.append("Unsupported reinsertion strategy \(reinsertionPlan.strategy.rawValue) for \(entry.key)")
                continue
            }

            guard let tableDef = definition.tableDefinition(id: entry.tableID) else {
                errors.append("Missing table definition \(entry.tableID) for \(entry.key)")
                continue
            }

            let table: TextTable
            do {
                table = try tableProvider(tableDef)
            } catch {
                errors.append("Failed to load table \(entry.tableID): \(error.localizedDescription)")
                continue
            }

            let codec = DefaultTextCodec(table: table)
            let encoded: [UInt8]
            do {
                encoded = try codec.encode(entry.editedTokens)
            } catch {
                errors.append("Encoding failed for \(entry.key): \(error.localizedDescription)")
                continue
            }

            let slotBytes: [UInt8]
            switch entry.terminationMode {
            case .fixedLength:
                slotBytes = encoded
            case .terminated(let terminator):
                slotBytes = encoded + [terminator]
            case .bitmaskTerminated(let mask, let value):
                guard let last = encoded.last else {
                    errors.append("\(entry.key) is empty; bitmask-terminated strings require a final byte")
                    continue
                }
                if (last & mask) != value {
                    errors.append("\(entry.key) must end with a byte matching mask \(String(format: "%02X", mask)) == \(String(format: "%02X", value))")
                    continue
                }
                if encoded.dropLast().contains(where: { ($0 & mask) == value }) {
                    errors.append("\(entry.key) contains an early bitmask terminator before the final byte")
                    continue
                }
                slotBytes = encoded
            case .custom:
                errors.append("Custom termination mode unsupported for \(entry.key)")
                continue
            }

            if slotBytes.count > entry.sourceLength {
                errors.append("\(entry.key) exceeds fixed slot size: needs \(slotBytes.count), has \(entry.sourceLength)")
                continue
            }

            let writeRange = entry.sourceOffset..<(entry.sourceOffset + entry.sourceLength)
            if occupiedRanges.contains(where: { $0.overlaps(writeRange) }) {
                errors.append("Overlapping write detected for \(entry.key) at \(entry.sourceOffset)")
                continue
            }
            occupiedRanges.append(writeRange)

            let padded = slotBytes + Array(repeating: 0x00, count: entry.sourceLength - slotBytes.count)
            do {
                try outputRom.write(bytes: padded, atPRGOffset: entry.sourceOffset)
                changedEntries.append(entry.key)
                if slotBytes.count < entry.sourceLength {
                    warnings.append("\(entry.key) shrank by \(entry.sourceLength - slotBytes.count) bytes; slot padded with 00")
                }
            } catch {
                errors.append("Write failed for \(entry.key): \(error.localizedDescription)")
            }
        }

        if !errors.isEmpty {
            return ReinsertionReport(
                changedEntries: changedEntries,
                warnings: warnings,
                errors: errors,
                outputRom: nil
            )
        }

        return ReinsertionReport(
            changedEntries: changedEntries,
            warnings: warnings,
            errors: errors,
            outputRom: outputRom
        )
    }
}
