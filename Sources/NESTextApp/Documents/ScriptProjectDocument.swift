import Foundation
import SwiftUI
import UniformTypeIdentifiers
import NESTextCore

extension UTType {
    static let nestextProject = UTType(exportedAs: "com.blarney.nestextproj")
}

struct ScriptProjectDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.nestextProject] }

    var project: ScriptProject

    init(project: ScriptProject = ScriptProject(romURL: URL(fileURLWithPath: ""), gameDefinitionID: "", entries: [], notes: [:])) {
        self.project = project
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw NESTextError.validationFailure("Unable to read project document")
        }
        project = try JSONDecoder().decode(ScriptProject.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(project)
        return .init(regularFileWithContents: data)
    }
}
