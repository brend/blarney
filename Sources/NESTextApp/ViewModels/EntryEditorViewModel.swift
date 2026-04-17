import Foundation
import NESTextCore

@MainActor
final class EntryEditorViewModel: ObservableObject {
    @Published var draftText: String = ""

    func load(entry: ScriptEntry, using controller: ProjectController) {
        draftText = controller.editedText(for: entry)
    }
}
