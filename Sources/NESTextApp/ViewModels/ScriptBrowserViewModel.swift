import Foundation
import NESTextCore

@MainActor
final class ScriptBrowserViewModel: ObservableObject {
    @Published var selectedGroupID: String?
    @Published var selectedEntryID: UUID?

    func entries(in script: ExtractedScript?) -> [ScriptEntry] {
        guard let script else { return [] }
        guard let selectedGroupID else {
            return script.allEntries
        }
        return script.groups.first(where: { $0.id == selectedGroupID })?.entries ?? []
    }
}
