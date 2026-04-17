import Foundation

public struct DefaultTextCodec: TextCodec {
    public let table: TextTable

    public init(table: TextTable) {
        self.table = table
    }

    public func decode(_ bytes: [UInt8]) throws -> [TextToken] {
        var result: [TextToken] = []
        var index = 0
        let mappings = table.decodeMappingsByLength
        let controlCodes = table.decodeControlCodesByLength

        while index < bytes.count {
            if let control = matchControl(at: index, bytes: bytes, controls: controlCodes) {
                index += control.bytes.count
                let parameterEnd = index + control.parameterLength
                guard parameterEnd <= bytes.count else {
                    throw NESTextError.decodeFailure("Control code \(control.name) has truncated parameters")
                }
                let parameters = Array(bytes[index..<parameterEnd])
                index = parameterEnd
                result.append(.control(ControlCode(name: control.name, bytes: control.bytes, parameters: parameters)))
                continue
            }

            if let mapping = matchMapping(at: index, bytes: bytes, mappings: mappings) {
                index += mapping.pattern.bytes.count
                result.append(.glyph(mapping.value))
                continue
            }

            throw NESTextError.decodeFailure(String(format: "Unknown byte sequence at index %d (0x%02X)", index, bytes[index]))
        }

        return result
    }

    public func encode(_ tokens: [TextToken]) throws -> [UInt8] {
        let reverseMap = table.reverseMappings
        let controlByName = table.controlCodeByName
        var out: [UInt8] = []

        for token in tokens {
            switch token {
            case .glyph(let glyph):
                guard let pattern = reverseMap[glyph] else {
                    throw NESTextError.encodeFailure("Unknown glyph '\(glyph)'")
                }
                out.append(contentsOf: pattern.bytes)
            case .control(let code):
                guard let control = controlByName[code.name] else {
                    throw NESTextError.encodeFailure("Unsupported control code '\(code.name)'")
                }
                guard code.parameters.count == control.parameterLength else {
                    throw NESTextError.encodeFailure("Control code '\(code.name)' expects \(control.parameterLength) parameters")
                }
                out.append(contentsOf: control.bytes)
                out.append(contentsOf: code.parameters)
            }
        }

        return out
    }

    private func matchMapping(at index: Int, bytes: [UInt8], mappings: [TableMapping]) -> TableMapping? {
        for mapping in mappings {
            let pattern = mapping.pattern.bytes
            let end = index + pattern.count
            guard end <= bytes.count else { continue }
            if Array(bytes[index..<end]) == pattern {
                return mapping
            }
        }
        return nil
    }

    private func matchControl(at index: Int, bytes: [UInt8], controls: [ControlCodeDefinition]) -> ControlCodeDefinition? {
        for control in controls {
            let end = index + control.bytes.count
            guard end <= bytes.count else { continue }
            if Array(bytes[index..<end]) == control.bytes {
                return control
            }
        }
        return nil
    }
}
