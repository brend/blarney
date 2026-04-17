import Foundation
import NESTextCore

public final class DefinitionService {
    public struct MatchResult {
        public let definition: GameDefinition
        public let isExactFingerprintMatch: Bool

        public init(definition: GameDefinition, isExactFingerprintMatch: Bool) {
            self.definition = definition
            self.isExactFingerprintMatch = isExactFingerprintMatch
        }
    }

    private let decoder: JSONDecoder
    private var tableCache: [String: TextTable] = [:]

    public init(decoder: JSONDecoder = JSONDecoder()) {
        self.decoder = decoder
    }

    public func loadBundledDefinitions() throws -> [GameDefinition] {
        let indexURL = try resourceURL(name: "index", ext: "json", subdirectory: "Definitions")
        let indexData = try Data(contentsOf: indexURL)
        let index = try decoder.decode(DefinitionIndex.self, from: indexData)

        return try index.definitions.map { filename in
            let url = try resourceURL(name: filename, ext: nil, subdirectory: "Definitions")
            let data = try Data(contentsOf: url)
            return try decoder.decode(GameDefinition.self, from: data)
        }
    }

    public func loadUserDefinition(from url: URL) throws -> GameDefinition {
        let data = try Data(contentsOf: url)
        return try decoder.decode(GameDefinition.self, from: data)
    }

    public func validate(definition: GameDefinition) throws {
        for plan in definition.extractionPlans {
            guard definition.regionDefinition(id: plan.regionID) != nil else {
                throw NESTextError.invalidDefinition("Extraction plan \(plan.id) references unknown region \(plan.regionID)")
            }
            guard definition.tableDefinition(id: plan.tableID) != nil else {
                throw NESTextError.invalidDefinition("Extraction plan \(plan.id) references unknown table \(plan.tableID)")
            }
        }

        for region in definition.textRegions {
            if let pointerID = region.pointerTableID,
               definition.pointerTableDefinition(id: pointerID) == nil {
                throw NESTextError.invalidDefinition("Region \(region.id) references unknown pointer table \(pointerID)")
            }
        }

        for plan in definition.reinsertionPlans {
            guard definition.regionDefinition(id: plan.regionID) != nil else {
                throw NESTextError.invalidDefinition("Reinsertion plan \(plan.id) references unknown region \(plan.regionID)")
            }
        }
    }

    public func matchDefinition(for rom: NESRom, candidates: [GameDefinition]) -> MatchResult? {
        let fp = ROMFingerprinting.fingerprint(rom: rom)

        for definition in candidates {
            guard let rule = definition.romFingerprint else { continue }
            if rule.matches(fp) {
                let exact = rule.prgCrc32 != nil || rule.fullSha256 != nil
                return MatchResult(definition: definition, isExactFingerprintMatch: exact)
            }
        }

        return nil
    }

    public func loadTable(for tableDefinition: TableDefinition) throws -> TextTable {
        if let cached = tableCache[tableDefinition.id] {
            return cached
        }

        guard tableDefinition.type == "json" else {
            throw NESTextError.invalidDefinition("Unsupported table type \(tableDefinition.type)")
        }

        let url = try resourceURL(name: tableDefinition.resource, ext: nil, subdirectory: "Tables")
        let data = try Data(contentsOf: url)
        let table = try TableLoader.load(from: data)
        tableCache[tableDefinition.id] = table
        return table
    }

    private func resourceURL(name: String, ext: String?, subdirectory: String) throws -> URL {
        let bundle = DefinitionsBundle.bundle
        let url: URL?
        if let ext {
            url = bundle.url(forResource: name, withExtension: ext, subdirectory: subdirectory)
                ?? bundle.url(forResource: name, withExtension: ext)
        } else {
            url = bundle.url(forResource: name, withExtension: nil, subdirectory: subdirectory)
                ?? bundle.url(forResource: name, withExtension: nil)
        }

        guard let url else {
            throw NESTextError.missingDefinition("Missing bundled resource \(subdirectory)/\(name)")
        }
        return url
    }
}

private struct DefinitionIndex: Codable {
    let definitions: [String]
}

private enum DefinitionsBundle {
    static var bundle: Bundle {
#if SWIFT_PACKAGE
        return .module
#else
        return Bundle(for: BundleToken.self)
#endif
    }
}

private final class BundleToken {}
