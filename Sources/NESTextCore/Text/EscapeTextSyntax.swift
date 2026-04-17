import Foundation

public enum EscapeTextSyntax {
    public static func render(tokens: [TextToken]) -> String {
        var out = ""
        for token in tokens {
            switch token {
            case .glyph(let text):
                out += text
            case .control(let code):
                if code.parameters.isEmpty {
                    out += "[\(code.name)]"
                } else {
                    let payload = code.parameters.map { String(format: "%02X", $0) }.joined(separator: ",")
                    out += "[\(code.name)(\(payload))]"
                }
            }
        }
        return out
    }

    public static func parse(_ text: String, table: TextTable) throws -> [TextToken] {
        let controlByName = table.controlCodeByName
        var tokens: [TextToken] = []
        var index = text.startIndex

        while index < text.endIndex {
            if text[index] == "[" {
                guard let end = text[index...].firstIndex(of: "]") else {
                    throw NESTextError.validationFailure("Unclosed control token")
                }

                let raw = String(text[text.index(after: index)..<end])
                let parsed = try parseControl(raw: raw, controlByName: controlByName)
                tokens.append(.control(parsed))
                index = text.index(after: end)
                continue
            }

            tokens.append(.glyph(String(text[index])))
            index = text.index(after: index)
        }

        return tokens
    }

    private static func parseControl(raw: String, controlByName: [String: ControlCodeDefinition]) throws -> ControlCode {
        let name: String
        let parameters: [UInt8]

        if let start = raw.firstIndex(of: "("), raw.hasSuffix(")") {
            name = String(raw[..<start])
            let paramChunk = String(raw[raw.index(after: start)..<raw.index(before: raw.endIndex)])
            parameters = try parseParameters(paramChunk)
        } else {
            name = raw
            parameters = []
        }

        guard let definition = controlByName[name] else {
            throw NESTextError.validationFailure("Unknown control code [\(name)]")
        }

        guard parameters.count == definition.parameterLength else {
            throw NESTextError.validationFailure("[\(name)] expects \(definition.parameterLength) parameters")
        }

        return ControlCode(name: name, bytes: definition.bytes, parameters: parameters)
    }

    private static func parseParameters(_ chunk: String) throws -> [UInt8] {
        let trimmed = chunk.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return []
        }

        return try trimmed
            .split(separator: ",")
            .map { part in
                let value = part.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "0x", with: "")
                    .replacingOccurrences(of: "$", with: "")
                guard let byte = UInt8(value, radix: 16) else {
                    throw NESTextError.validationFailure("Invalid control parameter '\(part)'")
                }
                return byte
            }
    }
}
